Rails.application.config.middleware.insert_before 0, Rack::Cors do
  # Development only
  if Rails.env.development?
    allow do
      origins "localhost"

      resource "/map/data.jon",
               headers: :any,
               methods: [ :get, :options ],
               credentials: true
    end
  end

  # Production only
  if Rails.env.production?
    allow do
      origins "https://universalis.board-law.com"

      resource "/map/data.json",
               headers: :any,
               methods: [ :get, :options ],
               credentials: true
    end
  end
end
