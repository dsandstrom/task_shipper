ARG RUBY_VERSION="3.4.12"

# Use the barebones version of Ruby
FROM ruby:$RUBY_VERSION

ARG BUNDLER_VERSION="4.0.24"
ARG NVM_VERSION="0.41.0"

# Install dependencies:
# - build-essential: To ensure certain gems can be compiled
# - nodejs: Compile assets
# - libpq-dev: Communicate with postgres through the postgres gem
# - postgresql-client-9.4: In case you want to talk directly to postgres
RUN apt-get update && apt-get install -qq -y build-essential nodejs libpq-dev --fix-missing --no-install-recommends
RUN mkdir /sockets

# Set an environment variable to store where the app is installed to inside
# of the Docker image.
ENV INSTALL_PATH=/project
RUN mkdir -p $INSTALL_PATH

# This sets the context of where commands will be ran in and is documented
# on Docker's website extensively.
WORKDIR $INSTALL_PATH

# Ensure gems are cached and only get updated when they change. This will
# drastically increase build times when your gems do not change.
COPY Gemfile Gemfile
COPY Gemfile.lock Gemfile.lock
RUN gem install bundler --version $BUNDLER_VERSION
RUN bundle config build.nokogiri --use-system-libraries
RUN bundle config set without "test development"
RUN bundle install

# Copy in the application code from your work station at the current directory
# over to the working directory.
COPY  . .

ENV RAILS_ENV=production

# Building assets requires nodejs, but using nvm to set the version
# Use bash for the shell
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Create a script file sourced by both interactive and non-interactive bash shells
ENV BASH_ENV="${HOME-/root}/.bash_env"
RUN touch "${BASH_ENV}"
RUN echo '. "${BASH_ENV}"' >> ~/.bashrc

# Download and install nvm
RUN curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v${NVM_VERSION}/install.sh | PROFILE="${BASH_ENV}" bash
RUN nvm install

RUN npm install --global yarn
RUN ./bin/yarn install

RUN ./bin/rails assets:precompile

# Expose a volume so that nginx will be able to read in assets in production.
VOLUME ["$INSTALL_PATH/public"]

# Start server
CMD ["bundle", "exec", "puma", "-C", "config/docker/puma/production.rb"]
