# SPDX-FileCopyrightText: Copyright (c) 2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'fileutils'
require 'open3'
require 'rbconfig'
require 'tmpdir'

def build(dir)
  Open3.capture2e(RbConfig.ruby, '-S', 'rake', 'pdf', chdir: dir)
end

Dir.mktmpdir do |dir|
  FileUtils.cp(File.expand_path('../Rakefile', __dir__), dir)
  FileUtils.mkdir_p(File.join(dir, 'tex'))
  source = File.join(dir, 'tex', 'fixture.tex')
  pdf = File.join(dir, 'target', 'fixture.pdf')
  File.write(source, <<~'TEX')
    \documentclass{article}
    \begin{document}
    Reference: \ref{missing-label}.
    \end{document}
  TEX
  older = Time.now - 10
  File.utime(older, older, source)
  first, first_status = build(dir)
  retained = File.exist?(pdf)
  second, second_status = build(dir)
  unless !first_status.success? && !second_status.success? &&
         first.include?('LaTeX output is not clean') &&
         second.include?('LaTeX output is not clean') &&
         !retained && !File.exist?(pdf)
    raise "Rejected PDF was not rebuilt and rejected again:\n#{first}\n#{second}"
  end
  File.write(source, <<~'TEX')
    \documentclass{article}
    \begin{document}
    A valid document.
    \end{document}
  TEX
  File.utime(older, older, source)
  valid, valid_status = build(dir)
  raise "Valid PDF failed:\n#{valid}" unless valid_status.success? && File.file?(pdf)

  stamp = File.mtime(pdf)
  cached, cached_status = build(dir)
  unless cached_status.success? && cached.include?('PDF is up to date:') && File.mtime(pdf) == stamp
    raise "Valid PDF was not reused:\n#{cached}"
  end
  puts 'Rejected PDF retry and valid PDF cache checks passed'
end
