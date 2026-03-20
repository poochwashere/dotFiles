# REFERENCE ONLY - no longer deployed by Home Manager.
# zsh config is now managed via programs.zsh in configuration.nix (initExtra).

# --- Oh My Zsh (optional: only if installed) ---
if [[ -d "${HOME}/.oh-my-zsh" ]]; then
  export ZSH="${HOME}/.oh-my-zsh"
  ZSH_THEME=""
  plugins=(git)
  source "$ZSH/oh-my-zsh.sh"
fi

# --- Pure prompt: prefer Nix, then Homebrew ---
if type prompt_pure_setup &>/dev/null; then
  prompt pure
elif [[ -d "$(brew --prefix 2>/dev/null)/share/zsh/site-functions" ]]; then
  fpath+=("$(brew --prefix)/share/zsh/site-functions")
  autoload -U promptinit; promptinit
  prompt pure
fi

# --- Direnv & SSH (aligns with nix configuration.nix) ---
eval "$(direnv hook zsh)"
ssh-add ~/.ssh/id_rsa 2>/dev/null

# --- iTerm2 shell integration ---
[[ -f "${HOME}/.iterm2_shell_integration.zsh" ]] && source "${HOME}/.iterm2_shell_integration.zsh"

# --- FZF ---
[[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh

# --- Aliases ---
alias k="kubectl"
alias kk="kubectl krew"

# --- Kube-ps1 (when available) ---
for _kube_ps1 in /opt/homebrew/share/kube-ps1.sh /usr/local/share/kube-ps1.sh; do
  if [[ -f "$_kube_ps1" ]]; then
    source "$_kube_ps1"
    PROMPT='$(kube_ps1)':$PROMPT$'\n'
    break
  fi
done
unset _kube_ps1

# --- Kubectl completion ---
source <(kubectl completion zsh 2>/dev/null) || true

# --- Functions ---
function get-app-permissions {
  if (( $# == 1 )); then
    for env in dev stg prod; do
      principalId=$(az identity show --name ${env}-$1-workload-identity -g ${env}-mfcloud-internal-rg 2>/dev/null | jq -r .principalId)
      echo "*---  ${env}     ---*"
      echo "${env}-$1-workload-identity Principal ID:" $principalId
      az role assignment list --all --assignee $principalId 2>/dev/null | jq ".[] | {name: .roleDefinitionName, scope: .scope}"
    done
  fi
}

conda_activate() {
  PYENV_VERSION=""
  conda activate "$1"
}

# --- Paths ---
export PATH="${PATH:+$PATH:}/usr/local/opt/libpq/bin"
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:${PATH}"
# fpath: let the shell discover completions (oh-my-zsh or system)
fpath=(
  "${HOME}/.oh-my-zsh/custom/completions" "${HOME}/.oh-my-zsh/plugins/git" "${HOME}/.oh-my-zsh/functions"
  "${HOME}/.oh-my-zsh/completions" "${HOME}/.oh-my-zsh/custom/functions" "${HOME}/.oh-my-zsh/custom/completions"
  /opt/homebrew/share/zsh/site-functions /usr/local/share/zsh/site-functions /usr/share/zsh/site-functions
  ${fpath[@]}
)

# --- Conda (miniconda from Homebrew cask) ---
if [[ -f "/opt/homebrew/Caskroom/miniconda/base/etc/profile.d/conda.sh" ]]; then
  . "/opt/homebrew/Caskroom/miniconda/base/etc/profile.d/conda.sh"
else
  __conda_setup="$('/opt/homebrew/Caskroom/miniconda/base/bin/conda' 'shell.zsh' 'hook' 2>/dev/null)"
  if [[ $? -eq 0 ]]; then
    eval "$__conda_setup"
  else
    export PATH="/opt/homebrew/Caskroom/miniconda/base/bin:${PATH}"
  fi
  unset __conda_setup
fi
export PATH="/opt/homebrew/Caskroom/miniconda/base/bin:${PATH}"

# --- Docker Desktop completions ---
if [[ -d "${HOME}/.docker/completions" ]]; then
  fpath=("${HOME}/.docker/completions" $fpath)
  autoload -Uz compinit
  compinit
fi

# --- NVM (when installed via Homebrew) ---
export NVM_DIR="${HOME}/.nvm"
[[ -s "/opt/homebrew/opt/nvm/nvm.sh" ]] && . "/opt/homebrew/opt/nvm/nvm.sh"
[[ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ]] && . "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"
