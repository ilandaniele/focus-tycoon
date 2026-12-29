require 'xcodeproj'

project_path = ARGV.fetch(0)
extensions_root = File.expand_path(ARGV.fetch(1))
project = Xcodeproj::Project.open(project_path)
source_root = File.dirname(File.expand_path(project_path))
app = project.native_targets.find { |target| target.product_type == 'com.apple.product-type.application' }
app_settings = app.build_configurations.first.build_settings
info = Xcodeproj::Plist.read_from_path(File.join(source_root, app_settings.fetch('INFOPLIST_FILE')))

def resolve(value, settings)
  value.to_s.start_with?('$(') ? settings.fetch(value[2..-2]) : value
end

bundle_id = resolve(info.fetch('CFBundleIdentifier'), app_settings)
version = resolve(info.fetch('CFBundleShortVersionString'), app_settings)
build = resolve(info.fetch('CFBundleVersion'), app_settings)
entitlements = File.join(extensions_root, 'AppBlocker.entitlements')
shared_sources = Dir[File.expand_path('../Shared/*.swift', extensions_root)].sort

EXTENSIONS = [
  { name: 'FocusMonitor', dir: 'Monitor', kit: false },
  { name: 'FocusShield', dir: 'Shield', kit: false },
  { name: 'FocusShieldAction', dir: 'Action', kit: false },
  { name: 'FocusReport', dir: 'Report', kit: true },
].freeze

def embed_phase(app, name, spec, path)
  phase = app.copy_files_build_phases.find { |existing| existing.name == name }
  phase ||= app.new_copy_files_build_phase(name)
  phase.dst_subfolder_spec = spec
  phase.dst_path = path
  phase
end

group = project.main_group.new_group('AppBlockerExtensions')
shared_refs = shared_sources.map { |path| group.new_reference(path) }

EXTENSIONS.each do |spec|
  dir = File.join(extensions_root, spec[:dir])
  target = project.new_target(:app_extension, spec[:name], :ios, '16.0', nil, :swift)
  target.product_type = 'com.apple.product-type.extensionkit-extension' if spec[:kit]
  sources = Dir[File.join(dir, '*.swift')].map { |path| group.new_reference(path) }
  target.add_file_references(sources + shared_refs)
  target.build_configurations.each do |config|
    config.build_settings.merge!(
      'PRODUCT_NAME' => '$(TARGET_NAME)',
      'PRODUCT_BUNDLE_IDENTIFIER' => "#{bundle_id}.#{spec[:dir].downcase}",
      'INFOPLIST_FILE' => File.join(dir, 'Info.plist'),
      'GENERATE_INFOPLIST_FILE' => 'NO',
      'CODE_SIGN_ENTITLEMENTS' => entitlements,
      'SWIFT_VERSION' => '5.0',
      'IPHONEOS_DEPLOYMENT_TARGET' => '16.0',
      'TARGETED_DEVICE_FAMILY' => '1,2',
      'MARKETING_VERSION' => version,
      'CURRENT_PROJECT_VERSION' => build,
      'APPLICATION_EXTENSION_API_ONLY' => 'YES',
      'SKIP_INSTALL' => 'YES',
      'DEVELOPMENT_TEAM' => app_settings['DEVELOPMENT_TEAM'],
      'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'],
    )
  end
  app.add_dependency(target)
  phase = if spec[:kit]
            embed_phase(app, 'Embed ExtensionKit Extensions', '16', '$(EXTENSIONS_FOLDER_PATH)')
          else
            embed_phase(app, 'Embed Foundation Extensions', '13', '')
          end
  phase.add_file_reference(target.product_reference).settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end

app.build_configurations.each do |config|
  existing = config.build_settings['CODE_SIGN_ENTITLEMENTS']
  if existing.nil? || existing.empty?
    config.build_settings['CODE_SIGN_ENTITLEMENTS'] = entitlements
  else
    path = File.join(source_root, existing)
    merged = Xcodeproj::Plist.read_from_path(path).merge(Xcodeproj::Plist.read_from_path(entitlements))
    Xcodeproj::Plist.write_to_path(merged, path)
  end
end

project.save
puts "Added #{EXTENSIONS.map { |spec| spec[:name] }.join(', ')} to #{app.name} (#{bundle_id})"
