# Extracting structured data from unstructured social media post using an LLM

In this toy example, I explore how an LLM can be used to extract structured information
from a Reddit post. Here the LLM determines the topic and the sentiment of the post.
I make use of the `{ellmer}` R package which provides some neat functionality
to make parallel LLM calls and convert the responses into a tidy dataframe. 


## Dev environment setup

The development environment of this project is encapsulated in a Docker container.

1. Install Docker. Follow the instructions on https://docs.docker.com/install/
2. Clone the GIT repository
   `git clone https://github.com/nz-stefan/llm-structered-extract-play`
3. Open file `.Renviron-template` and follow instructions to set up your `OPENAI_API_KEY`.
4. Setup development Docker container
   `bin/setup-environment.sh`
   You should see lots of container build messages
5. Spin up the container
   `bin/start_rstudio.sh`
6. Open `http://localhost:8794` in your browser to start a new RStudio session
7. Install R packages required for this app. Type the following instructions into the R session window of RStudio
   `renv::restore()`

The installation will take a few minutes. The package library will be installed into
the `renv/library` directory of the project path.