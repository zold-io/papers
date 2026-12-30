# SPDX-FileCopyrightText: Copyright (c) 2024-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'fileutils'
require 'tmpdir'

Dir.mktmpdir('pdf-freshness-', File.expand_path('..', __dir__)) do |directory|
  FileUtils.cp(File.expand_path('../Rakefile', __dir__), directory)
  Dir.chdir(directory) do
    FileUtils.mkdir_p(%w[tex images/archive target])
    File.write('tex/paper.tex', <<~'LATEX')
      \documentclass{article}
      \begin{document}
      A paper.
      \end{document}
    LATEX
    baseline = Time.now - 60
    File.utime(baseline, baseline, 'tex/paper.tex')
    stale = %w[main.bib tex/main.cls tex/deck.cls tex/_version.tex images/archive/logo.png].reject do |input|
      File.write(input, '')
      File.utime(baseline + 2, baseline + 2, input)
      File.write('target/paper.pdf', '')
      File.utime(baseline + 1, baseline + 1, 'target/paper.pdf')
      system(RbConfig.ruby, '-S', 'rake', 'pdf', exception: true)
      File.utime(baseline, baseline, input)
      File.size?('target/paper.pdf')
    end
    abort "Shared input changes did not rebuild the PDF for #{stale.join(', ')}" unless stale.empty?
  end
end
