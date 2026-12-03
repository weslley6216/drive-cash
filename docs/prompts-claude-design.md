# Prompts pendentes para o Claude Design

## Dados pessoais — ações da foto de perfil viram "x" no canto do avatar

Arquivo: `screen-perfil.jsx` (`PerfilAvatar`, `PerfilFotoSheet`, `PerfilFotoPopover`, `ScreenPerfil`, `ScreenPerfilDesktop`).

```
Atualize a tela "Dados pessoais" (screen-perfil.jsx) para refletir o comportamento já implementado no app: as ações da foto de perfil deixaram de usar sheet/popover.

1. Avatar com foto (PerfilAvatar, photo=true):
   - O toque no avatar e no botão de câmera abre o seletor de arquivo direto, igual ao estado sem foto. Não existe mais o passo intermediário "Ações da foto".
   - aria-label do avatar: "Escolher foto" nos dois estados; câmera continua "Trocar foto".
   - Novo botão de remover no canto superior direito do avatar, espelhando a câmera:
     <button aria-label="Remover foto" className="absolute -top-1 -right-1 w-7 h-7 rounded-full bg-white border border-slate-200 shadow-sm flex items-center justify-center text-slate-500">
       <Icon name="x" size={14} strokeWidth={2.4} />
     </button>
   - O "x" só aparece quando há foto. Sem foto o avatar fica como está (inicial + câmera).

2. Remova PerfilFotoSheet (celular) e PerfilFotoPopover (desktop), junto com as props `sheet` (ScreenPerfil) e `popover` (ScreenPerfilDesktop) e as variações do canvas que as exibem.

3. Remoção é imediata, sem confirmação: tocar no "x" remove a foto e mostra o PerfilToast "Foto removida" (top-[132px] no celular), que já existe — mantenha a prop `removed`.

4. Fluxo de enquadrar (PerfilCrop*, modal no desktop) não muda.

Motivo: o menu nativo do iOS (Fototeca / Tirar Foto / Escolher Arquivo) se ancora no elemento tocado; disparado de dentro do sheet ele abria no meio da parte inferior da tela, longe do avatar. O "x" no canto é o padrão de apps e elimina o passo extra.
```
