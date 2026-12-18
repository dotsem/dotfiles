#   ;,//;,    ,;/
#  o:::::::;;///
# >::::::::;;\\\
#   ''\\\\\'" ';\

set -U fish_greeting ''

set -gx EDITOR nano
set -gx VISUAL code
set -gx RUSTC_WRAPPER sccache

# paths
fish_add_path ~/.local/bin
fish_add_path ~/go/bin
fish_add_path ~/flutter/bin
fish_add_path ~/.cargo/bin
fish_add_path ~/.dotnet/tools

# temp paths
fish_add_path ~/.platformio/packages/toolchain-xtensa-esp32s3/bin

# shell config
if status is-interactive

    # load plugins
    # ------------

    # better prompt
    if type -q starship
        starship init fish | source
    end

    # better cd
    if type -q zoxide
        zoxide init fish | source
    end

    # faster node manager
    if type -q fnm
        fnm env --use-on-cd | source
    end

    # history
    if type -q atuin
        atuin init fish | source
    end

    # abbreviations
    # -------------

    abbr --add .. 'cd ..'
    abbr --add ... 'cd ../..'
    abbr --add .3 'cd ../../..'

    # better ls
    if type -q eza
        abbr --add ls 'eza --icons --group-directories-first'
        abbr --add ll 'eza -al --icons --group-directories-first'
        abbr --add lt 'eza -aT --icons --group-directories-first' # Tree view
    end

    # git
    abbr --add gs 'git status'
    abbr --add stash 'git stash -u'

    # clipboard
    if set -q WSL_DISTRO_NAME
        abbr --add clipboard clip.exe
    else
        abbr --add clipboard 'xsel -ib'
    end

    # docker
    abbr --add dcd 'docker compose down'
    abbr --add dcu 'docker compose up'

    # pnpm
    abbr --add pp pnpm

    # just
    abbr --add j just

    # shutdown now
    abbr --add nuke 'shutdown now'

    # editors
    abbr --add zed zeditor
    abbr --add ag antigravity

    abbr --add semgrep 'docker run --rm -v $(pwd):/src semgrep/semgrep semgrep scan --config auto --error'
    abbr --add gitleaks 'docker run --rm -v $(pwd):/repo zricethezav/gitleaks:latest detect --source=/repo -v'

    # functions
    # ---------

    function cl
        cd $argv[1]
        eza --icons --group-directories-first
    end

    function cdf
        for profile in shared linux
            if test -d ~/.dotfiles/$profile/$argv[1]
                cd ~/.dotfiles/$profile/$argv[1]/.config/$argv[1]
                return
            end
        end
        echo "cdf: no package '$argv[1]' in ~/.dotfiles/{shared,linux}" >&2
        return 1
    end

    function sail

        if test -f ./vendor/bin/sail
            sh ./vendor/bin/sail $argv
        else
            echo "No sail script found."
        end
    end

    # python venv
    function auto_venv --on-variable PWD
        if test -f .venv/bin/activate.fish
            if not set -q VIRTUAL_ENV
                source .venv/bin/activate.fish
            end
        else if set -q VIRTUAL_ENV
            deactivate
        end
    end

    # modern nix-shell alternative
    function ns
        nix shell (string replace -r '^' 'nixpkgs#' $argv)
    end

    # pnpm
    set -gx PNPM_HOME "/home/sem/.local/share/pnpm"
    if not string match -q -- $PNPM_HOME $PATH
        set -gx PATH "$PNPM_HOME" $PATH
    end
    # pnpm end
    mise activate fish | source

end

# >>> C# Dev Kit .NET environment >>>
set -gx DOTNET_ROOT /usr/share/dotnet
fish_add_path --path --move -- /usr/bin
# <<< C# Dev Kit .NET environment <<<
