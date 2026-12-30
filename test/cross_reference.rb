# SPDX-FileCopyrightText: Copyright (c) 2024-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'fileutils'
require 'tmpdir'

Dir.mktmpdir('cross-reference-', File.expand_path('..', __dir__)) do |directory|
  FileUtils.cp(File.expand_path('../Rakefile', __dir__), directory)
  FileUtils.mkdir_p(File.join(directory, 'tex'))
  File.write(File.join(directory, 'tex', 'paper.tex'), <<~'LATEX')
    \documentclass{article}
    \begin{document}
    \section{Introduction}\label{sec:intro}
    See Section~\ref{sec:intro}.
    \end{document}
  LATEX
  unless system(RbConfig.ruby, '-S', 'rake', 'pdf', chdir: directory)
    abort 'A clean PDF build cannot resolve a section reference without a bibliography'
  end
end
