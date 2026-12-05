import Anthropic from "@anthropic-ai/sdk";

// Read ANTHROPIC_API_KEY from the .env file in the repository root, five
// folders up from this script. The path is built from the script's own
// location (import.meta.url), so it works from any folder; with no argument,
// loadEnvFile() would look for .env in the folder you run the command from.
process.loadEnvFile(new URL("../../../../../.env", import.meta.url));

const client = new Anthropic();

const MODEL = process.env.LLM_MODEL ?? "claude-sonnet-5";

const response = await client.messages.create({
  model: MODEL,
  max_tokens: 256,
  messages: [{ role: "user", content: "What is a neural network in one sentence?" }],
});

console.log(response.content[0].text);
