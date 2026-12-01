unless Rails.env.test?
  password = ENV.fetch("SEED_PASSWORD")
  admin_password = ENV.fetch("ADMIN_PASSWORD")

  User.find_or_create_by!(email: "admin@example.test") do |user|
    user.name = "Synthetic Administrator"
    user.password = admin_password
    user.password_confirmation = admin_password
    user.role = :administrator
  end

  editor = User.find_or_create_by!(email: "editor@example.test") do |user|
    user.name = "Synthetic Editor"
    user.password = password
    user.password_confirmation = password
    user.role = :editor
  end

  source = Source.find_or_create_by!(title: "Synthetic Guidance — Sleep") do |record|
    record.owner = "Prototype team"
  end

  source.source_versions.find_or_create_by!(label: "v1") do |version|
    version.extracted_text = "Adults should rest.\nSeek support if symptoms persist."
    version.status = :completed
    version.meaningful_changes = []
  end

  Resource.find_or_create_by!(slug: "sleep-preparation") do |resource|
    resource.title = "Preparing for sleep"
    resource.body = "Adults should rest and seek support if sleep symptoms persist."
    resource.status = :published
  end

  puts "Seeded synthetic local accounts: admin@example.test and editor@example.test"
end
