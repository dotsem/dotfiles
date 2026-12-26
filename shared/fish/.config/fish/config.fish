#   ;,//;,    ,;/
#  o:::::::;;///
# >::::::::;;\\\
#   ''\\\\\'" ';\

set -U fish_greeting ''

set -gx EDITOR nano
set -gx VISUAL code
set -gx RUSTC_WRAPPER sccache

# Session-only (--global --path): the default writes a universal fish_user_paths into the tracked
# fish_variables, which carried linux /home/sem paths to macos, where /home is autofs and every
# command lookup then stalled ~7ms per entry. Missing dirs are skipped, so linux-only paths drop out.
fish_add_path --global --path ~/.local/bin
fish_add_path --global --path ~/go/bin
fish_add_path --global --path ~/flutter/bin
fish_add_path --global --path ~/.cargo/bin
fish_add_path --global --path ~/.dotnet/tools

# temp paths
fish_add_path --global --path ~/.platformio/packages/toolchain-xtensa-esp32s3/bin

# shell config
if status is-interactive

    # Source a tool's init script from a cache instead of generating it on every shell start
    # (starship+atuin+zoxide cost ~600ms per launch). The cache is keyed on the resolved
    # binary and the arguments, so a nix upgrade or a changed flag regenerates it.
    function __cached_init
        set -l bin (command -s $argv[1]); or return
        set -l key (path resolve $bin) $argv[2..]
        set -l file ~/.cache/fish/init/$argv[1].fish
        read -l cached <$file.key 2>/dev/null
        if test "$cached" != "$key"; or not test -s $file
            mkdir -p (path dirname $file)
            $argv >$file; or return
            echo $key >$file.key
        end
        source $file
    end

    # load plugins
    # ------------

    # better prompt
    __cached_init starship init fish --print-full-init

    # better cd
    __cached_init zoxide init fish

    # history
    __cached_init atuin init fish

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

    # macos
    if test (uname) = Darwin
	abbr --add update 'env -C ~/nix-config just mac'
    end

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
    set -gx PNPM_HOME $HOME/.local/share/pnpm
    fish_add_path --global --path $PNPM_HOME
    # pnpm end

end

# >>> C# Dev Kit .NET environment >>>
set -gx DOTNET_ROOT /usr/share/dotnet
fish_add_path --path --move -- /usr/bin
# <<< C# Dev Kit .NET environment <<<
