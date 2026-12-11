require 'json'

# ==========================================
# 1. CONFIGURATION
# ==========================================
INPUT_FILE = 'Bioetika Test Answers.txt'

unless File.exist?(INPUT_FILE)
  puts "Error: Could not find '#{INPUT_FILE}'"
  exit
end

raw_text = File.read(INPUT_FILE)

# ==========================================
# 2. DATA CLEANUP
# ==========================================
# Remove artifacts
raw_text.gsub!(/\\s*/, '')

# Remove page breaks / form feeds
raw_text.gsub!(/\f/, '')

# Ignore everything from "Fogalmak:" onwards so it doesn't break parsing
raw_text = raw_text.split("Fogalmak:").first

# Split into the 3 sections using flexible Regex (handles missing spaces)
sections = raw_text.split(/(?=1\.\s*Igaz\/hamis kérdések:|2\.\s*Egy feleletválasztós:|3\.\s*Többfeleltválasztós)/)

tf_text     = sections.find { |s| s.match(/1\.\s*Igaz\/hamis kérdések:/) } || ""
single_text = sections.find { |s| s.match(/2\.\s*Egy feleletválasztós:/) } || ""
multi_text  = sections.find { |s| s.match(/3\.\s*Többfeleltválasztós/) } || ""

$results = []

# ==========================================
# 3. PARSERS
# ==========================================

# --- A. True/False Parser ---
def parse_true_false(text)
  blocks = text.split(/^(\d+)\.\s+/)
  blocks.shift # Remove header

  blocks.each_slice(2) do |num, content|
    clean_content = content.strip.gsub(/\s+/, ' ')

    # Matches the question text, then "igaz" or "hamis" (with or without a dot) at the very end
    match = clean_content.match(/(.*?)\s+(igaz|hamis)\.?$/i)
    if match
      question = match[1].strip
      correct_answer = match[2].downcase == 'igaz' ? 'Igaz' : 'Hamis'

      $results << {
        question: "<b>Igaz-Hamis</b><br> #{question}",
        choices: ["Igaz", "Hamis"],
        answer: [correct_answer]
      }
    end
  end
end

# --- B. Multiple / Single Choice Parser ---
def parse_choices(text, label)
  blocks = text.split(/^(\d+)\.\s+/)
  blocks.shift # Remove header

  blocks.each_slice(2) do |num, content|
    lines = content.split("\n").map(&:strip).reject(&:empty?)

    question_text = ""
    choices = []
    correct_answers = []
    current_letter = 'A'

    lines.each do |line|
      # Look for X (correct) or  (incorrect)
      if line.match(/^(X|)\s*(.*)/)
        is_correct = ($1 == 'X')
        choice_text = $2.strip
        choices << "#{current_letter} – #{choice_text}"
        correct_answers << current_letter if is_correct
        current_letter = current_letter.next
      elsif choices.empty?
        # If we haven't hit choices yet, it's still part of the question text
        question_text += " " + line
      else
        # If a choice spans multiple lines (rare, but good for safety)
        choices[-1] += " " + line
      end
    end

    $results << {
      question: "<b>#{label}</b><br> #{question_text.strip}",
      choices: choices,
      answer: correct_answers
    }
  end
end

# ==========================================
# 4. EXECUTION
# ==========================================

parse_true_false(tf_text)
parse_choices(single_text, "Egyetlen választás")
parse_choices(multi_text, "Többszörös választás")

# Output directly to console (Add a comma after each to copy-paste easily)
$results.each do |obj|
  puts JSON.generate(obj) + ","
end