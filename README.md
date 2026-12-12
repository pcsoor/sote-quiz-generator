# SOTE Quiz Generator

Turns a plain-text question bank into a timed quiz that runs in any browser. Each quiz is a single HTML file you can send to anyone. It needs no server or install.

## Usage

```bash
ruby quiz.rb "Quiz title" [questions.txt] [answers.txt]
```

```bash
ruby quiz.rb "Cardiology Final"
# → quizes/cardiology_final.html
```

- The two input files default to `questions.txt` and `answers.txt`.
- Running it again with the same title never overwrites: you get `cardiology_final_2.html`, `_3.html` and so on.
- It warns about questions that have no answer, or whose answer letter isn't one of the choices.

Requires Ruby 2.7+ and no gems.

## Input format

`questions.txt`: a numbered question, then one choice per line. Long questions or choices can wrap onto several lines.

```text
1. Which of these are mammals?
A) Dolphin
B) Shark
C) Bat

2. Which planet is the largest?
A) Mars
B) Jupiter
```

`answers.txt`: the question number and its correct letters.

```text
1. A, C
2. B
```

Question numbers must match between the two files.

Questions with one correct answer are labelled _Egyetlen választás_ (single choice); those with several, _Többszörös választás_ (multiple choice).

## Taking a quiz

Open the generated HTML file in a browser. The start screen shows your progress and these settings:

| Setting             | What it does                                                                       |
| ------------------- | ---------------------------------------------------------------------------------- |
| Number of questions | How many questions this round has.                                                 |
| Time limit          | Seconds per question, shown as a bar that empties. `0` turns the timer off.        |
| Shuffle answers     | Puts the choices in a new order each time, so you can't learn answers by position. |
| Practice mode       | Shows the right answer straight after each question instead of only at the end.    |

The quiz remembers your settings for next time.

Tick every correct answer. A question counts only if your selection matches the key exactly. At the end you see your score and a review of each question. **Hibák újra** (retry mistakes) starts a new round with only the questions you missed.

A question counts as mastered once you answer it correctly. New rounds show unmastered questions first. The start screen shows how many you've mastered, and **Haladás törlése** (reset progress) clears that count. Progress is saved in the browser, separately for each quiz.

## Customising

All quizzes are built from `template.html`. Change the design or behaviour there, then regenerate. The template must keep the `{{TITLE}}`, `{{STORAGE_KEY}}` and `{{QUESTIONS}}` placeholders.

## Files

```text
quiz.rb          # questions + answers → quizes/<title>.html
template.html    # page design and quiz logic
quizes/          # generated quizzes
```
