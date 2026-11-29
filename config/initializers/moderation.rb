# How pictures and text are checked (see Moderation). Development uses the real
# models when compose.yaml says so; tests always use the fake.
Rails.application.configure do
  config.x.moderation_classifier = Rails.env.test? ? "fake" : ENV.fetch("MODERATION_CLASSIFIER", "none")
  config.x.moderation_models_dir = ENV["MODERATION_MODELS_DIR"]
end
