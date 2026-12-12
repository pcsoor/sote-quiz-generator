require 'json'
require 'cgi'

# Builds a self-contained quiz page from a questions file and an answers file.
#
#   ruby quiz.rb "Quiz title" [questions.txt] [answers.txt]
#
# The page is written to quizes/<title>.html. If that file already exists,
# a number is added (<title>_2.html, <title>_3.html, ...) instead of overwriting.
#
# questions.txt            answers.txt
#   1. Question text         1. A, C
#   A) First choice          2. B
#   B) Second choice
#   C) Third choice

Encoding.default_external = Encoding::UTF_8

TEMPLATE   = File.join(__dir__, 'template.html')
OUTPUT_DIR = File.join(__dir__, 'quizes')
SINGLE     = 'Egyetlen választás'
MULTIPLE   = 'Többszörös választás'

title, questions_file, answers_file = ARGV.map { |a| a.dup.force_encoding(Encoding::UTF_8) }
questions_file ||= 'questions.txt'
answers_file   ||= 'answers.txt'

if title.nil? || title.strip.empty?
  warn 'Usage: ruby quiz.rb "Quiz title" [questions.txt] [answers.txt]'
  exit 1
end

[questions_file, answers_file, TEMPLATE].each do |path|
  abort "File not found: #{path}" unless File.exist?(path)
end

# ---------- 1. Parse answers: "12. A, C" ----------

answers = {}
File.foreach(answers_file) do |line|
  next unless line.strip =~ /\A(\d+)\.\s*(.*)\z/
  answers[$1] = $2.split(',').map(&:strip).reject(&:empty?)
end

# ---------- 2. Parse questions ----------

questions = []
current = nil

File.foreach(questions_file) do |line|
  line = line.strip
  next if line.empty?

  if line =~ /\A(\d+)\.\s+(.*)\z/            # "12. Question text"
    current = { id: $1, text: $2, choices: [] }
    questions << current
  elsif line =~ /\A([A-Z])\)\s+(.*)\z/ && current   # "A) Choice"
    current[:choices] << [$1, $2]
  elsif current && current[:choices].any?    # choice continues on next line
    current[:choices].last[1] += " #{line}"
  elsif current                              # question continues on next line
    current[:text] += " #{line}"
  end
end

abort "No questions found in #{questions_file}" if questions.empty?

LETTERS = ('A'..'Z').to_a

quiz = questions.map do |q|
  choices = q[:choices].sort_by(&:first)
  letters = choices.map(&:first)
  correct = answers.fetch(q[:id], [])

  if correct.empty?
    warn "Warning: question #{q[:id]} has no answer in #{answers_file}"
  elsif (correct - letters).any?
    warn "Warning: question #{q[:id]} answer #{correct.join(', ')} doesn't match its choices #{letters.join(', ')}"
  end

  {
    type:     correct.size > 1 ? MULTIPLE : SINGLE,
    question: q[:text],
    choices:  choices.map(&:last),
    # Answers point at positions, so they stay right even if the file skips a letter
    answer:   letters.each_index.select { |i| correct.include?(letters[i]) }.map { |i| LETTERS[i] }
  }
end

# ---------- 3. Pick an output name that doesn't overwrite anything ----------

slug = title.downcase
            .tr('áéíóöőúüű', 'aeiooouuu')
            .gsub(/[^a-z0-9]+/, '_')
            .gsub(/\A_|_\z/, '')
slug = 'quiz' if slug.empty?

Dir.mkdir(OUTPUT_DIR) unless Dir.exist?(OUTPUT_DIR)
name = slug
n = 1
name = "#{slug}_#{n += 1}" while File.exist?(File.join(OUTPUT_DIR, "#{name}.html"))
output = File.join(OUTPUT_DIR, "#{name}.html")

# ---------- 4. Fill in the template ----------

# "</" inside a <script> block would end it early
to_js = ->(value) { JSON.generate(value).gsub('</', '<\/') }

html = File.read(TEMPLATE)
missing = %w[{{TITLE}} {{STORAGE_KEY}} {{QUESTIONS}}].reject { |p| html.include?(p) }
abort "#{TEMPLATE} is missing placeholders: #{missing.join(', ')}" if missing.any?

html = html.gsub('{{TITLE}}') { CGI.escapeHTML(title) }
           .sub('{{STORAGE_KEY}}') { to_js.("usedQuestions_#{name}") }
           .sub('{{QUESTIONS}}') { "[\n" + quiz.map { |q| "      #{to_js.(q)}" }.join(",\n") + "\n    ]" }

File.write(output, html)
puts "Wrote #{output} (#{quiz.size} questions)"
