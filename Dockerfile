# Use the barebones version of Ruby
FROM ruby:3.4.12

# Optionally set a maintainer name to let people know who made this image.
# MAINTAINER

# Install dependencies:
# - build-essential: To ensure certain gems can be compiled
# - nodejs: Compile assets
# - libpq-dev: Communicate with postgres through the postgres gem
# - postgresql-client-9.4: In case you want to talk directly to postgres
RUN apt-get update && apt-get install -qq -y build-essential nodejs libpq-dev --fix-missing --no-install-recommends
RUN apt-get install -qq -y nginx --fix-missing --no-install-recommends
RUN mkdir /sockets

# Set an environment variable to store where the app is installed to inside
# of the Docker image.
ENV INSTALL_PATH=/project
RUN mkdir -p $INSTALL_PATH
RUN mkdir -p $INSTALL_PATH/tmp/pids

# This sets the context of where commands will be ran in and is documented
# on Docker's website extensively.
WORKDIR $INSTALL_PATH

# Ensure gems are cached and only get updated when they change. This will
# drastically increase build times when your gems do not change.
COPY Gemfile Gemfile
COPY Gemfile.lock Gemfile.lock
RUN gem install bundler --version 4.0.24
RUN bundle config build.nokogiri --use-system-libraries
RUN bundle config set without "test development"
RUN bundle install

# Copy in the application code from your work station at the current directory
# over to the working directory.
COPY . .

# Copy nginx config
COPY ./config/docker/nginx/default /etc/nginx/sites-available/default

ENV RAILS_ENV=production

# RUN bin/rails assets:precompile

# Expose a volume so that nginx will be able to read in assets in production.
VOLUME ["$INSTALL_PATH/public"]
EXPOSE 80

# Start servers
CMD ["bundle", "exec", "puma", "-C", "config/docker/puma/production.rb"]
