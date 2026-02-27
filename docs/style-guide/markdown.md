# Markdown Style Guide

This guide outlines the style, standards, best practices, tips and tricks for writing markdown documents in this project.

## Documentation philosophy

The following principles guide our documentation efforts:

### Essential documentation

A small set of fresh and accurate docs works better than a sprawling collection of documentation in different states of repair. Strive for:

- Identifying what your project needs: release docs, API docs, testing guidelines
- Deleting outdated content frequently and in small batches
- Taking ownership of documentation and keeping it up to date with the same priority as tests

### Better is better than best

Fast iteration helps everyone. For long-term improvement, authors must stay productive when making short-term improvements.

As a reviewer of documentation:

1. Accept changes and trust that writers will address comments
1. Offer specific alternatives rather than leaving vague comments
1. For major changes, start your own follow-up rather than expanding the scope
1. Block submission if the change worsens documentation

As an author:

1. Avoid wasting time with trivial arguments
1. Focus on making documentation better today rather than perfect someday

## File organization

Follow these guidelines for organizing files in the repository:

### Naming conventions

- **Documentations**:
  - Choose file names that match page titles and fit within their file paths
  - Use lowercase letters and dashes (-) for spaces in file names
    - e.g., `my-document.md`
  - Use sequential numbering if ordering matters or is important
    - e.g., `001-my-document.md`, `002-another-document.md`
  - Add prefixes after the sequential number to categorize files if needed
    - e.g., `0001-adr-my-document.md`, `0001-nfr-another-document.md`
- **Images**: Add sequential numbering as suffix if needed
  - e.g., `001-my-image-001.png`, `002-my-diagram-001.svg`
- **Directories**:
  - Use lowercase letters and dashes (-) for spaces in directory names
    - e.g., `docs/adr`, `docs/nfr`, `docs/style-guide`
- **File extensions**:
  - Use `.md` for markdown files
  - Use `.mmd` for Mermaid diagrams
  - Use `.png` or `.svg` for images when possible
  - Use `.drawio.png` for Draw.io diagrams

### Directory structure

- Organize files in a logical directory structure
  - e.g., `docs/adr/`, `docs/nfr/`, `docs/standards/`
- Store images in the `docs/images/` directory or relevant subdirectory
- If applicable, add a `README.md` file in each directory that describes its contents

## Document structure

The standard layout for markdown documents in this project is as follows:

```markdown
# Title

Short description of the document.

- [Title](#title)
  - [Topic](#topic)
    - [Subtopic](#subtopic)
    - [Another subtopic](#another-sub-topic)
      - [Sub-subtopic](#sub-subtopic)
  - [Another Topic](#another-topic)
    - [Another subtopic](#another-subtopic-1)
  - [Conclusion](#conclusion)
  - [References](#references)
  - [Appendices](#appendices)
    - [Appendix A: Information](#appendix-a-information)
    - [Appendix B: Another information](#appendix-b-another-information)

## Topic

Short introduction, or instructions for the topic.

- **Key takeaway**: Description of the key takeaway
- **Another key takeaway**: Description of another key takeaway
- **Yet another key takeaway**: Description of yet another key takeaway

### Subtopic

Short description of the subtopic.

- **Key takeaway**: Description of the key takeaway
- **Another key takeaway**: Description of another key takeaway
- **Yet another key takeaway**: Description of yet another key takeaway

### Another subtopic

Short description of another subtopic.

- **Key takeaway**: Description of the key takeaway
- **Another key takeaway**: Description of another key takeaway
- **Yet another key takeaway**: Description of yet another key takeaway

#### Sub-subtopic

Short description of the sub-subtopic.

- **Key takeaway**: Description of the key takeaway
- **Another key takeaway**: Description of another key takeaway
- **Yet another key takeaway**: Description of yet another key takeaway

## Another topic

Short description of another topic

- **Key takeaway**: Description of the key takeaway
- **Another key takeaway**: Description of another key takeaway
- **Yet another key takeaway**: Description of yet another key takeaway

### Another subtopic

Short description of another subtopic.

- **Key takeaway**: Description of the key takeaway
- **Another key takeaway**: Description of another key takeaway
- **Yet another key takeaway**: Description of yet another key takeaway

## Conclusion

Summarize the key points discussed in the document

## References

- [Reference 1](URL): Brief description
- [Reference 2](URL): Brief description

## Appendices

### Appendix A: Information

Any supplementary information that doesn't fit in the main document.

### Appendix B: Another information

Another supplementary information that doesn't fit in the main document.
```

### Layout components

The components of the document layout are as follows:

- **Title**: Use a clear and descriptive title that reflects the document's content
- **Description**: Each section starts with a clear and concise overview of the document's purpose
- **Table of Contents (TOC)**: Use tools (e.g. editor plugins) to automatically generate Table of Contents
- **Hierarchical structure**: Use nested headings (###, ####) for logical organization of content
- **Key takeaways**: Each topic should have a list with each item highlighting important points using bullet points with bold headings
- **Conclusion**: Summarize the main points to reinforce the document's message
- **References**: Cite sources and provide reading materials
- **Appendices**: Include supplementary information that might be useful but isn't essential to the main content

## Line length

Markdown content should follow an 80-character line limit:

- This helps with tooling integration
- It works well with code search and text editors
- It improves version control diff readability

Exceptions to the 80-character rule include:

- Links
- Tables
- Headings
- Code blocks

Example of a long link that can exceed the line limit:

```markdown
[Example link](https://example.com/path/to/long/url/that/exceeds/eighty/characters)
```

## Trailing whitespace

Don't use trailing whitespace. Use a trailing backslash to break lines if needed:

```markdown
For a specific rare case that needs a line break,\
use a backslash at the end of the line.
```

Better practice: avoid hard breaks altogether. A blank line creates a paragraph break.

## Markdown format

- **Avoid HTML**: Use Markdown syntax over HTML whenever possible
- Use **GitHub Flavored Markdown** for compatibility with GitHub features
- Use **UTF-8** encoding for all markdown file

## Formatting elements

Explanation of formatting elements used in markdown documents are as follows:

### Headings

Headings provide structure to your document and help readers navigate content.

- **Style**: Use ATX-style headings (using # symbols). Add a space after the # symbol
- **Levels**:
  - Use a single H1 (#) for the document title, ideally matching the filename
  - Followed by top-level sections with H2 (##) and deeper
  - Do not skip heading levels (e.g., H2 directly to H4)
- **Uniqueness**: Headings at the same level within a page/document must be unique to ensure distinct anchor links
- **Spacing**: Use blank lines before and after headings for readability
- **Content**: Focus on what the user can achieve or needs to know. Keep headings concise
- **Capitalization**: Use sentence case for headings (capitalize the first word and proper nouns)

### Lists

Lists organize content in a structured format that improves readability.

- **Introduction**: Introduce lists with a clear introductory sentence ending in a colon or period
- **Key takeaway**: Use a bold heading for the key takeaway, followed by a colon
- **Separators**: Avoid using more than one `:` in the same line in the list. Use `-` for next separators
- **Capitalization**: Capitalize the first letter of each list item
- **Punctuation**: Omit the period in lists unless they end with abbreviations
- **Types**:
  - Use ordered lists for sequential steps
  - Use unordered lists (dash `-`) for non-sequential items

#### Use lazy numbering for ordered lists

For longer lists that may change, use "lazy" numbering with `1.` for all items which automatically updates the numbers when they're rendered:

```markdown
1. First item
1. Second item
   1. First nested item
   1. Second nested item
1. Third item
```

### Links

- **Syntax**:
  - Prefer inline links `[Link text](URL)` for clarity
  - Use reference links for long URLs or when URLs appear more than once:

  ```markdown
  This [important concept][ref1] comes up again later.

  More text...

  Remember that [important concept][ref1] from earlier?

  [ref1]: https://example.com/path/to/important/concept/with/long/url
  ```

- **Link text**: Use informative link text that shows the content of the link destination
  - Avoid generic text like "click here," "link," or raw URLs

  ```markdown
  <!-- Don't do this: -->
  See more information [here](details.md) or check out this [link](overview.md).

  <!-- Instead, do this: -->
  See the [detailed specifications](details.md) or check out the [project overview](overview.md).
  ```

- **Paths**: Use explicit paths (absolute paths from root of the project) for internal links to other documents in the repository
  - e.g., [.markdownlint.yml](/.markdownlint.yml)
  - Avoid using full URLs for internal links unless it's necessary(e.g. linking within Issue templates, etc.):

  ```markdown
  <!-- Don't do this for internal links if possible -->
  [Link text](https://github.com/myorg/myrepo/blob/main/path/to/file.md)
  ```

### Code Formatting

Proper code formatting improves readability and helps readers distinguish code from regular text.

- **Inline Code**: Put code elements, commands, filenames, paths, and keywords in single backticks (`code`)
- **Code Blocks**: Wrap multi-line code in triple backticks (```). Include language specification for syntax highlighting:
  - Skip prompts like `$` or `C:\\`
  - Put explanations before code blocks
  - Comment output sections

  ```bash
  # Example command
  echo "Hello, World!"
  # Output: Hello, World!
  ```

- **Good/Bad**: Use `Don't do this` and `Do this instead` to show good and bad practices:

  ```yaml
  # Don't do this:
  - name: Unsafe script
    run: |
      title="${{ github.event.pull_request.title }}"
      if [[ ${title} =~ ^octocat ]]; then
        echo "PR title starts with 'octocat'"
      fi

  # Do this instead:
  - name: Safe script
    env:
      TITLE: ${{ github.event.pull_request.title }}
    run: |
      if [[ ${TITLE} =~ ^octocat ]]; then
        echo "PR title starts with 'octocat'"
      fi
  ```

- **Placeholders**: Mark replaceable values with angle brackets and backticks (`<value>`)

  ```markdown
  Use the command `git commit -m "<commit message>"` to commit changes.
  ```

### Images

Images enhance documentation by providing visual context and explanation.

- **Alt Text**: Always provide descriptive alt text that explains the image content:

  ```markdown
  ![Alt text describing the image](path/to/image.png "Optional title")
  ```

- **Placement**: Place images near the relevant text they support or illustrate
- **Image size**: Optimize for web viewing while maintaining clarity
- **Display size**: Use HTML attributes for display size if needed:

  ```html
  <img src="image-url" alt="Alt Text" width="50%">
  ```

> [!NOTE]
> This is one of the rare exception for mixing HTML in markdown

- **Storage**: Store images in the `docs/images/` directory

### Tables

Tables organize structured data in a way that's easy to scan and compare.

- **Structure**: Format tables with proper alignment:

  ```markdown
  | Header 1 | Header 2 | Header 3 |
  |----------|----------|----------|
  | Row 1    | Data     | Data     |
  | Row 2    | Data     | Data     |
  ```

- **Introduction**: Introduce tables with a sentence explaining their purpose
- **Usage guidelines**:
  - Use tables for data with three or more related fields per item
  - Use tables to compare features or parameters across categories
  - Avoid tables when data could be better represented in a list or paragraph
  - For large tables, consider using spreadsheets like Google Sheets etc. then export as markdown or provide a link to the spreadsheet

### Diagrams

Diagrams help visualize complex concepts, workflows, and relationships.

- **Mermaid**: Create diagrams using Mermaid syntax for version-controlled diagrams:

  ```mermaid
  graph TD;
      A-->B;
      A-->C;
      B-->D;
      C-->D;
  ```

- **draw.io**: Use draw.io for more complex diagrams. Export as `.drawio.png` and include them in markdown:

  ```markdown
  ![Diagram description](path/to/diagram.drawio.png "Diagram title")
  ```

- **Introduction**: Introduce diagrams with a sentence explaining their purpose
- **Complexity**: Keep diagrams focused - break complex diagrams into simpler ones if needed

### GitHub Markdown Alerts

Use alerts for highlighting important information readers should notice in the main text.

- **Positioning**: For warnings and cautions, place alerts before the content they relate to, not after
- **Sequential alerts**: Use `---` to properly render alerts in sequence when needed. Generally, avoid using more than one alert per section

```markdown
> [!NOTE]
> Useful information that users should know, even when skimming content.
---
> [!TIP]
> Helpful advice for completing tasks better or more efficiently.
---
> [!IMPORTANT]
> Key information users need to know to achieve their goal.
---
> [!WARNING]
> Urgent info that needs immediate user attention to avoid problems.
---
> [!CAUTION]
> Advises about risks or negative outcomes of certain actions.
```

The above renders like this:

> [!NOTE]
> Useful information that users should know, even when skimming content.
---
> [!TIP]
> Helpful advice for completing tasks better or more efficiently.
---
> [!IMPORTANT]
> Key information users need to know to achieve their goal.
---
> [!WARNING]
> Urgent info that needs immediate user attention to avoid problems.
---
> [!CAUTION]
> Advises about risks or negative outcomes of certain actions.

### Footnotes

Footnotes provide supplementary information without disrupting the main text flow

- **Syntax**: Use footnotes for supplementary information or references:

  ```markdown
  This is a sentence with a footnote.[^1]

  [^1]: This is the footnote text.
  ```

The above appears like this:

This is a sentence with a footnote. [^1]

[^1]: This is the footnote text.

- **Placement**: Define footnotes at the end of the section or document
- **Usage**: Use sparingly for citations, supplementary context, or clarifications

## Quality assurance

### Code block validation

Code blocks should be properly validated to ensure they work as expected.

- **Formatting**: Make sure to use properly formatted and linted code
- **Syntax**: Ensure the code follows the project's style guide if there is one
- **Tested codes**: For highly complex code, ideally use code that has passing unit tests within the project and provide a link to the tests

### Linters and formatters

Use the following tools to ensure consistency and adherence to the style guide:

## Tools

- **CI**: Use the following tools for CI checks:
  - **Linter/formatter**: [markdownlint-cli2](https://github.com/DavidAnson/markdownlint-cli2) - Lints and formats markdown files
  - **Spelling**: [cspell](https://github.com/streetsidesoftware/cspell): A spell checker
  - **Writing**:
    - [proselint](https://github.com/amperser/proselint): Checks for common English prose issues
    - [write-good](https://github.com/btford/write-good): Linter for passive voice, weasel words, etc.
    - [textlint](https://github.com/textlint/textlint): A pluggable linting tool for text files
    - [alex](https://github.com/get-alex/alex): Linter for compliance and inclusivity
- **local**: Use [pre-commit](https://github.com/pre-commit/pre-commit) to run these tools locally before committing changes
  - `markdownlint-cli2`
  - `cspell`
- **Checks**: Do not merge PR with markdown that:
  - Fails any of the above checks

## Writing

This section covers voice, tones, grammar, and punctuation rules for writing documentation.

### Voice and tone

Match your documentation's voice and tone to the target audience and content purpose:

- **Get to the point**: Start with the key takeaway. Front-load keywords for scanning
- **Make it simple**: Use simple language and avoid jargon. Prune unnecessary words
- **Be brief**: Don't give the reader more information than they need
- **Shorter is better**: Reduce the number of words. Use short sentences and paragraphs
- **Clear and concise**: Prefer short sentences and bullet points for clarity
- **Consistent**: Apply terminology, capitalization, and formatting consistently throughout your document
- **Helpful**: Help readers complete tasks or understand concepts
- **Approachable**: Use warmer tones when appropriate while maintaining professional standards

### Capitalization

Follow these guidelines in content:

- **Sentence-style capitalization**:
  - Capitalize the first word of a sentence, heading, title, UI label (such as the name of a button or checkbox), or standalone phrase
  - Capitalize proper nouns
  - Use lowercase for everything else
- Always capitalize the first word of a new sentence. Rewrite sentences that start with a word that's always lowercase
- Don't use all uppercase for emphasis(It's OK to use italic sparingly for emphasis)
- Don't use internal capitalization (such as AutoScale or e-Book) unless it's part of a brand name
- Don't capitalize when using the spelled-out form of an acronym unless it's a proper noun

```markdown
<!-- Don't do this: -->
The Application Programming Interface

<!-- Do this instead: -->
The application programming interface
```

- When a slash connects words, capitalize the word after the slash if the word before the slash has capitalization
  - e.g. Country/Region, Turn on the On/Off toggle
- Consider resource names of a product as product names
  - e.g. GitHub Issue, GitHub Pull Request, GitHub Repository

Use sentence-style capitalization in most titles and headings: capitalize the first word and lowercase the rest

Exceptions:

- Proper nouns, including brand, product, and service names, are always capitalized
- If a title or heading includes a colon, capitalize the first word after it

Examples:

- Watch your favorite HD movies, TV shows, and more
- Choose the version that's right for you
- Can a search engine predict the World Cup winner?

> [!NOTE]
> Heading 1 is generally the single place to use title-style capitalization in this project.

#### Title-style capitalization

Title-style capitalization is capitalizing most words in a title or heading. Use it sparingly and when it's necessary

e.g. product and service names, the names of blogs, book and song titles, article titles in citations, white paper titles, and titles of people (Vice President or Director of Marketing)

When using title-style capitalization, follow these guidelines:

- Always capitalize the first and last words
  - Example: A Home to Go Back To
- Don't capitalize a, an, or the unless it's the first word
  - Examples: The Official Blog
- Don't capitalize prepositions of four or fewer letters (such as on, to, in, up, down, of, and for) unless the preposition is the first or last word
  - Examples: How to Personalize Windows, To Personalize Windows
- Don't capitalize and, but, or, nor, yet, or so unless it's the first word or the last word
  - Example: Monitoring and Operating a Private or Hybrid Cloud
- Capitalize all other words, including nouns, verbs (including is and other forms of be), adverbs, adjectives, and pronouns (including this, that, and its)
  - Examples: Enterprise Agility Is Not an Oxymoron, This Is All There Is
- Capitalize the word after a hyphen if it requires capitalization when standing alone or if it appears as the last word
  - Examples: Self-Paced Training, Five Essential Snap-ins
- Capitalize the first word of labels and terms that appear in UI and APIs unless they're always lowercase
- In programming languages, follow the traditional capitalization of keywords and other special terms

### Acronyms

Acronyms and abbreviations affect clarity, voice, and searchability. Follow these guidelines:

- **Don't create acronyms from product or feature names**: Always spell out product and feature names
- **Use familiar acronyms**: Use acronyms when you know most of your audience knows them well
  - e.g., API, URL, HTTP, HTML, CSS, USB, SQL, XML, JSON, URL, FAQ
- **Spell out terms on first use**: When using an acronym, spell out the term followed by the acronym in parentheses on first mention

```markdown
The Internal Development Platform (IDP) is a web-based application that provides access to self-service tools for cloud resources.
```

- **Use acronyms in headings properly**: Avoid introducing acronyms in titles or headings. If necessary, spell out the term in the following body text

#### Format acronyms properly

- **Lowercase** the spelled-out term except for proper nouns:
  - infrastructure as a service (IaaS)
  - dynamic-link library (DLL)
  - High-Definition Multimedia Interface (HDMI)

- **Articles**: Use "a" or "an" based on pronunciation, not spelling:
  - a DLL (pronounced "dee-el-el")
  - an ISP (pronounced "eye-ess-pee")
  - a URL (pronounced "you-are-el")

- **Plurals**: Add a lowercase "s" to make an acronym plural:
  - APIs
  - URLs

- **Possessives**: Avoid possessive form with acronyms unless they refer to a person or organization:
  - ✓ the IDE enhancements
  - ✓ the purpose of the FAQ
  - ✓ the CEO's blog

### Punctuation

Consistent punctuation improves readability and maintains a professional appearance in documentation.

#### Periods

- **Skip periods** in:
  - Titles and headings
  - UI labels
  - Standalone phrases
  - List items

  Example:

  ```markdown
  ## Move a tile

  1. Press and hold the tile
  1. Drag to the new location
  ```

- **Use periods** in:
  - Complete sentences in body text
  - After initials in names (J.P. Morgan)
  - After abbreviations (etc., i.e., e.g.)

- **When introducing a list**:
  - Use a colon if the introduction is a sentence fragment or the list completes the thought
  - Use a period if the introduction is a complete sentence and the list items are distinct thoughts

#### Commas

- Use the serial (Oxford) comma in a series of three or more items:

  ```markdown
  Android, iOS, and Windows
  ```

- Use a comma to separate main clauses with coordinating conjunctions (and, but, or, nor, for, so, yet):

  ```markdown
  Documentation describes the product, and it helps users succeed.
  ```

- Use a comma after introductory phrases:

  ```markdown
  With the latest update, you can access new features.
  ```

- Use commas for adjectives that you can reorder or separate with "and" without changing meaning:

  ```markdown
  Use the innovative, built-in features to improve your workflow.
  ```

- Use commas to surround years in complete dates within sentences:

  ```markdown
  The release on February 4, 2025, introduced series of improvements.
  ```

- Place commas inside quotation marks when following US conventions

- Don't use a comma:
  - Between the month and year when you don't include a specific date
  - Between verbs in a compound predicate (two verbs applying to one subject)
  - To join independent clauses without a conjunction (use a semicolon instead)

- Consider rewriting long or complex sentences with commas for better readability

#### Colons / Semicolons

- **Colons**:
  - Use to introduce lists, examples, or explanations
  - Always capitalize the first word after a colon in a title or heading
  - In regular text, capitalize after a colon when a complete sentence follows it

- **Semicolons**:
  - Use to separate items in a complex list where the items contain commas
  - Use to separate related independent clauses without a conjunction
  - Avoid overuse - prefer short, clear sentences instead

#### Dashes and hyphens

- **Em dashes (—)**:
  - Use without spaces on either side
  - Use to set off a break in thought, an aside, or explanatory element

    ```markdown
    Use pipelines—logical groups of activities—to group related tasks.
    ```

- **En dashes (–)**:
  - Use for ranges
    - e.g. pages 12–20
  - Use to show connections between terms
    - e.g. client–server architecture

- **Hyphens (-)**:
  - Use in compound words and phrases as needed for clarity
    - e.g. user-friendly interface
  - Use when two or more words function as a unit modifier before a noun
    - e.g. real-time monitoring

#### Spacing

- Use one space after periods, question marks, exclamation points, and colons
- Don't add spaces around dashes or hyphens, but add spaces if they are a separator
- Add spaces before opening parentheses and after closing parentheses
- Don't add spaces after opening parentheses and before closing parentheses (the opposite of the above)
- Don't add spaces before commas, semicolons, colons, periods, question marks, or exclamation points

### Quotation marks

- Use double quotation marks ("") for most purposes
- Use single quotation marks ('') for quotes within quotes
- For technical content, use quotation marks for UI strings that match the UI
- Don't use quotation marks for emphasis. Use italic formatting instead

## Document maintenance best practices

### Content review cycles

Good documentation requires regular maintenance to remain accurate and useful:

- **Regular reviews**: Set a schedule to review high-impact documentation every 3-4 months
- **Change-driven reviews**: Update documentation whenever related code, APIs, or features change
- **Usage-based prioritization**: Focus on frequently accessed documents first
- **Version tagging**: Tag documentation with version information when applicable

### Handling time-limited content

When content has a known end date (such as beta features, previews, or temporary limitations):

1. Mark it as temporary or time-limited
1. Include the expected end date when known
1. Create a tracking issue/reminder to update or remove it
1. Add an "update banner" for content nearing its end date

### Version management

For projects with different versions:

- Show which version the documentation applies to
- Use branches or version-specific directories for major version differences
- Use version dropdown selectors when needed
- Highlight backward-incompatible changes

### Deprecation notices

When documenting deprecated features:

1. Mark the item as deprecated with a prominent notice
1. Note when the feature will no longer be available (if known)
1. Provide migration paths and alternatives
1. Link to replacement functionality documentation

Example:

```markdown
> [!WARNING]
> We've deprecated `legacy_function()` and will remove it in version 3.0.
> Please use `new_function()` instead. See the [migration guide](migration.md)
> for conversion help.
```

### Documentation archiving

Rather than deleting documentation for older versions:

- Move it to an archived section
- Mark it as deprecated or archived
- Maintain it for users on legacy versions
- Provide clear links to current documentation

## Documenting user interface elements

When referring to UI elements in documentation, consistency is key. Follow these conventions:

### Buttons and interactive elements

Format UI buttons and interactive elements in bold:

```markdown
Click **Save** to store your changes.
```

Do not add the word "button" unless it's needed for clarity:

```markdown
<!-- Do this: -->
Click **Submit**.
<!-- Don't do this: -->
Click the **Submit** button.
```

### Menu and navigation elements

Describe the full path to navigate through menus, using `->` to show hierarchy:

```markdown
Go to **Settings `->` Advanced `->` Developer options**.
```

### Form labels and input fields

Format form fields in bold and use descriptive text:

```markdown
Enter your username in the **Username** field.
```

### Checkboxes and radio buttons

Describe the action as "select" or "clear":

```markdown
Select **Enable notifications** to receive updates.
Clear **Show hidden files** to simplify the view.
```

### Dropdown menus

Describe selecting from dropdowns consistently:

```markdown
From the **Branch** dropdown, select **main**.
```

### Dialog boxes and modals

Name dialog boxes by their title or purpose:

```markdown
In the Confirmation dialog, click **Proceed**.
```

### Dynamic elements and states

Be clear about states when elements can change:

```markdown
When the toggle shows **On**, the feature is active.
```

### Screenshots

When using screenshots:

1. Use them sparingly and when text instructions aren't enough
1. Highlight the relevant UI elements
1. Keep screenshots minimal and focused
1. Update screenshots when the UI changes
1. Always provide text alternatives

```markdown
![The Repository Settings page with the Security tab highlighted.](/docs/images/example.png)
```

### PR Best Practices

When submitting documentation changes:

- Provide screenshots of rendered content when relevant
- Tag subject matter experts for technical review
- Include before/after comparisons for major rewrites
- Consider splitting large document changes into smaller, focused PRs

### Branch Strategy

- Generally, use `docs/` prefix for documentation changes
- For major or breaking changes, consider using `feat/` prefix

### Peer Review Guidelines

When reviewing documentation changes:

- Check technical accuracy
- Verify examples work as described
- Confirm adherence to style guidelines
- Check links and references
- Look for inclusivity and accessibility issues

## References

- [Google Markdown Style Guide](https://google.github.io/styleguide/docguide/style.html)
- [GitHub Markdown Style Guide](https://github.com/github/docs/blob/main/contributing/content-style-guide.md)
- [Microsoft Style Guide](https://learn.microsoft.com/en-us/style-guide/welcome/)
- [Google Developer Documentation Style Guide](https://developers.google.com/style)
