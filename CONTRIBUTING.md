# Contributing to SimpleCommander
First off, thank you for considering contributing to SimpleCommander! Your support, whether it's reporting a bug, suggesting a feature, or submitting a pull request, is invaluable to this project. SimpleCommander is a fork of [Nimble Commander](https://github.com/mikekazakov/nimble-commander), maintained by one person in their free time, so any meaningful help can make a significant difference.

Please report problems and ideas for SimpleCommander in this repository, not to the Nimble Commander project.

## Table of Contents
- [Reporting Bugs](#reporting-bugs)
- [Suggesting Enhancements](#suggesting-enhancements)
- [Helping Other Users](#helping-other-users)
- [Localizations](#localizations)
- [Documentation](#documentation)
- [Sharing](#sharing)
- [Testing](#testing)
- [Code Contributions](#code-contributions)
- [Using LLMs and AI Coding Assistants](#using-llms-and-ai-coding-assistants)

## Reporting Bugs
Bug reports are crucial for making SimpleCommander more reliable and user-friendly, as the tool's versatility means use cases can vary significantly.
Before submitting a new report, please check the [documentation](Docs/Help.md), particularly the [F.A.Q. section](Docs/Help.md#frequently-asked-questions), to see if your question or issue is already addressed.
Known bugs are tracked in the [Issues](https://github.com/bombadiltom/simplecommander/issues) section.
If the issue has already been reported, feel free to add your information to the existing report or subscribe to updates.
Otherwise please provide as detailed a description as possible.
This includes specifying the versions of SimpleCommander and macOS you're using, along with a step-by-step guide on how to reproduce the issue.
Don't hesitate to attach any logs or screenshots if applicable.
Please be aware that the resources available for maintaining and further developing this project are quite limited, so not all issues can be addressed quickly.

## Suggesting Enhancements
Your suggestions for modifying existing functionality and introducing new features are appreciated.
To ensure these suggestions are effectively considered, please adhere to the following tips:  
- Start by ensuring you're using the latest version of SimpleCommander, as your enhancement may already be implemented.  
- Review the [Discussions](https://github.com/bombadiltom/simplecommander/discussions) and [Issues](https://github.com/bombadiltom/simplecommander/issues) sections to see if your idea has already been suggested.
- If an existing issue matches your suggestion, contribute to that discussion instead of creating a new one.
- Verify your idea aligns with the project's scope and goals.
- It's up to you to present a convincing case highlighting the benefits of this feature to the project's developers, or consider developing the feature yourself for contribution.
- Choose a clear and descriptive title for your suggestion to make the issue easy to identify.
- Provide a detailed, step-by-step explanation of your proposed enhancement.
- Highlight the current behavior, what you expected instead, and why.
- Mention any alternatives that didn't meet your needs.
- Including screenshots can be very helpful to illustrate your points.
- Share why you think this enhancement will benefit most SimpleCommander users.
- If possible, provide examples of this functionality in other applications.

## Helping Other Users
Got experience with SimpleCommander or insights on common questions? Your expertise can make a big difference! Consider lending a hand to fellow users. Whether answering questions, sharing tips, or providing feedback on their projects, your knowledge helps build a supportive and vibrant SimpleCommander community. Visit the [Discussions](https://github.com/bombadiltom/simplecommander/discussions) section to start helping today.

## Localizations
SimpleCommander is currently available in English, Russian and Simplified Chinese. If you're proficient in another language and interested in helping to make SimpleCommander accessible to more users worldwide, your skills could be invaluable. To participate in translating SimpleCommander into additional languages, please reach out to express your interest.

## Documentation
The [user guide](Docs/Help.md) for SimpleCommander is in its early stages, and any help expanding this documentation would greatly benefit the project. If you notice something missing from the documentation or think an explanation could be clearer, your contributions to improve these areas would be highly appreciated.

## Sharing
A single post from you can go a long way. You can support this project by sharing information about it. Whether it's mentioning SimpleCommander on forums, submitting reviews, or talking about your experience, every bit of exposure helps.

## Testing
Help improve SimpleCommander by building the latest version from `main` and using it day to day.
It’s impossible to account for every usage scenario, edge case, or unique setup, so your feedback on these pre-release versions is invaluable for catching issues early and ensuring a smoother experience in the next official release.

## Code Contributions
Contributions to the codebase are greatly appreciated, whether they come in the form of bug fixes, feature implementations, or improvements to existing features.
If you're interested in contributing code to SimpleCommander, here's how to get started: 
  1. Discuss your ideas: If you have an idea for a new feature or a significant change, it's a good idea to discuss it with the project maintainer first.
     This can be done through the [Issues](https://github.com/bombadiltom/simplecommander/issues) section or the [Discussions](https://github.com/bombadiltom/simplecommander/discussions) forum.
     Getting feedback early on can save time and ensure that your efforts align with the project's direction.
  2. Look at the build instructions: Please refer to the [Building](Docs/Building.md) document in the repository.     
  3. Follow the code style: Make sure your changes closely follow the existing code style and that linters and tests pass.
     Try to keep changes small and localized.
     If possible, prefer a couple of smaller, separate changes instead of a single large one.
  4. Submit a Pull Request: Once you've made your changes and tested them, submit a pull request.
     Be sure to provide a clear and detailed description of your contributions, including the reasons behind the changes and any additional information that might help review your pull request.
  5. Be patient and prepared to adjust: Be ready to revise your proposed changes if required.

## Using LLMs and AI Coding Assistants
Pull requests written with the help of LLMs (Claude, ChatGPT, Copilot and friends) are welcome 🤖 – the changes that turned Nimble Commander into SimpleCommander were made that way.
The usual rules still apply, whoever (or whatever) typed the code:
  - You understand the change and can explain it in the review. "The AI wrote it" is not an answer to a question.
  - You built it and tried it in the running app, and the existing tests still pass.
  - The description says what the change does and why, in your own words. Please mention that an assistant helped, e.g. with a `Co-Authored-By:` line in the commit.
  - Keep it small and focused: an assistant makes it easy to change a lot at once, which makes it hard to review.
  - No made-up APIs, settings or test results. Check what the assistant claims before you submit it.
