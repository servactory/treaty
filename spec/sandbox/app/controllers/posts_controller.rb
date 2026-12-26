# frozen_string_literal: true

class PostsController < ApplicationController
  treaty :index do
    provide :posts, from: :load_posts

    provide :meta_string, from: "String"
    provide :meta_integer, from: 1
    provide :meta_proc, from: -> {}
  end

  treaty :create do
    provide :post, from: :load_post
  end

  # Wrong on purpose: there is no `Posts::InvalidClassTreaty`.
  treaty :invalid_class

  private

  def load_posts
    ["Post"]
  end

  def load_post
    "Post"
  end
end
