require 'json'

# ==========================================
# 1. CONFIGURATION
# ==========================================

QUESTIONS_FILE = 'questions.txt'
ANSWERS_FILE   = 'answers.txt'

# ==========================================
# 2. THE LOGIC
# ==========================================

def parse_data(questions_text, answers_text)
  answer_map = {}

  # 1. Parse Answers
  answers_text.each_line do |line|
    line = line.strip
    next if line.empty?

    # Matches "439. C" or "442. A, E"
    if line.match(/^(\d+)\.\s*(.*)/)
      id = Regexp.last_match(1)
      letters = Regexp.last_match(2).split(',').map(&:strip).reject(&:empty?)
      answer_map[id] = letters
    end
  end

  # 2. Parse Questions
  results = []
  current_id = nil
  current_q_text = ""
  current_choices = []

  questions_text.each_line do |line|
    line = line.strip
    next if line.empty?

    if line.match(/^(\d+)\.\s+(.*)/)
      # Save the previous question block if it exists
      if current_id
        results << build_json_object(current_id, current_q_text, current_choices, answer_map)
      end

      # Start a new question block
      current_id = Regexp.last_match(1)
      current_q_text = Regexp.last_match(2)
      current_choices = []

    elsif line.match(/^([A-Z])\)\s+(.*)/)
      # Process choice lines
      letter = Regexp.last_match(1)
      text = Regexp.last_match(2)
      current_choices << "#{letter} – #{text}"

    else
      # Handle multi-line question text by appending it with a space
      if current_id
        current_q_text += " " + line
      end
    end
  end

  # Save the final question block after the loop finishes
  if current_id
    results << build_json_object(current_id, current_q_text, current_choices, answer_map)
  end

  return results
end

def build_json_object(id, question, choices, answer_map)
  correct_answers = answer_map[id] || []
  sorted_choices = choices.sort

  {
    question: "<b>Többszörös választás</b><br> #{question}",
    choices: sorted_choices,
    answer: correct_answers
  }
end

# ==========================================
# 3. EXECUTION AND OUTPUT
# ==========================================

# Verify files exist
unless File.exist?(QUESTIONS_FILE) && File.exist?(ANSWERS_FILE)
  puts "Error: Could not find input files."
  puts "Please ensure '#{QUESTIONS_FILE}' and '#{ANSWERS_FILE}' are in the same folder as this script."
  exit
end

questions_raw = File.read(QUESTIONS_FILE)
answers_raw   = File.read(ANSWERS_FILE)

parsed_objects = parse_data(questions_raw, answers_raw)

# Print each JSON object followed by a comma
parsed_objects.each do |obj|
  puts JSON.generate(obj) + ","
end