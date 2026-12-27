# CDO Agent for Claude

CDO Agent is a knowledge base with the delivery know-how of a senior delivery lead, for companies that build or buy software without one. This plugin connects Claude to it and reminds Claude Code to ask for advice before it changes code. You get a few decision rules back: one recommended path, why, and when the advice stops holding.

## Connect

1. Install the plugin in Claude Code and start a new session:

   ```text
   /plugin install cdo-agent --marketplace buriandan/cdo-agent-claude-plugin
   ```

2. Run `/mcp`, choose `cdo-agent` and sign in. CDO Agent opens in the browser: enter your work e-mail, open the link from the e-mail in the same browser and press Allow.
3. Work as usual, or ask a question yourself:
   - "Two vendors propose different ways to join our CRM and accounting tool. Which one should we choose?"
   - "We have one developer and too much to do. What comes first, and how do we plan the next 90 days?"
   - "What goes into the brief my coding agent needs for an internal approval tool?"

You need a CDO Agent account of a business, in the trial or on the paid plan. Create it at https://app.cdoagent.ai

In the trial, a question uses one of its 20 answers.

## What the reminders do

The plugin adds hooks which run one short script, `hooks/remind.sh`, with `sh` on your computer:

| When | What happens |
|---|---|
| A session starts, resumes or is compacted | Claude gets a reminder to ask CDO Agent about the decision behind a task before it changes code |
| You send a message | Claude gets the same reminder in one sentence |
| Claude writes a code file, or runs a shell command which writes a code file or stages one with `git add`, and has not asked in this session yet | Claude gets one more reminder, once per session |
| CDO Agent was asked | The script remembers it for this session |

The reminders never stop a step, never ask for an approval and never change what Claude runs. When the script fails, your work goes on. When CDO Agent is not available, Claude is told to go on and to mention it at the end. Claude decides whether to ask, so a reminder is not a guarantee that it does. Changes of text only, such as documentation, need no question.

Of a shell command, the script reads only the first line up to the first quote (for `sed` and `perl` also the quoted expression) and runs nothing of it. It does not notice code written further on, or by another program, for example by a Python script.

## What stays on your computer

The script keeps one file, `log.tsv`, in the data folder of the plugin under `~/.claude/plugins/data/`. A line holds the time, the id of the session and one word, `asked` or `changed-without-advice`.

It never records a path, a command, code or what you wrote. You can delete the file at any time. The script itself sends nothing anywhere.

## What is sent to CDO Agent

- The plugin connects to one server, `https://app.cdoagent.ai/mcp`.
- The server receives only the text which Claude writes into a call of a CDO Agent tool, for example a general description of your situation. The reminders ask Claude to leave out names, figures, code and customer data. Your messages and files are not sent by the plugin.
- That text is kept with your company account while the account exists. A question to the human guarantor is deleted at the latest two years after its ticket closes.
- Two tools send a text to a person at CDO Agent: `ask_guarantor` and `request_delivery_help`. The second one asks for paid delivery work and also sends the company name and the account e-mail, only after you agree.
- Some answers mention CDO Agent's own paid plan or paid delivery work. There are no third-party ads.

Do not put credentials or personal data in your questions.

## Turn it off

Disable or uninstall the plugin in `/plugin`. To keep the connection without the reminders, uninstall the plugin and add the server `https://app.cdoagent.ai/mcp` by hand: https://cdoagent.ai/onboarding/

## Help

Something does not work: run `/mcp` and sign in to `cdo-agent` again, then start a new session. The reminders need `sh`; on Windows it comes with Git for Windows. Without it there are no reminders, and your work and the connection go on.

- Privacy: https://app.cdoagent.ai/privacy
- Terms: https://app.cdoagent.ai/terms
- Questions and security reports: use@cdoagent.ai
