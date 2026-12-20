<p align="center">
  <img src="assets/icon/app_icon.png" width="110" alt="Pill Reminder Logo" />
</p>

<h1 align="center">💊 Pill Reminder</h1>

<p align="center">
  Um app leve e fofo em <strong>Flutter / Dart</strong> para <strong>Android e iOS</strong> feito para acompanhar sua rotina de remédios sem estresse.
</p>

---

## ✨ Funcionalidades

- **Fluxo de boas-vindas (Onboarding):** começa do zero, pergunta seu nome, deixa escolher o tema favorito, ativa as permissões e já cadastra o primeiro remédio.
- **Calendário semanal interativo:** acompanhe os dias da semana com indicadores de status (*Tomado*, *Pulado* ou *Pendente*) e barra de progresso diária.
- **Alarmes e notificações reais (Android & iOS):**
  - **Modo Alarme:** toca continuamente em loop no canal de alarme com vibração e abre a tela cheia *Hora do Remédio* para confirmar a dose e salvar direto no calendário (ou adiar por 10 minutos).
  - **Modo Notificação:** alternável por remédio em 1 toque para disparar apenas uma notificação simples com botões rápidos.
- **6 temas dinâmicos:** troque as cores do app (e do mascote da pílula!) ao vivo entre:
  - 💜 **Roxo e Preto** *(Original)*
  - 💚 **Verde e Branco** *(Estilo Palmeiras)*
  - ❤️ **Vermelho e Preto** *(Estilo Flamengo)*
  - 💙 **Azul e Preto** *(Noite Azul)*
  - ☁️ **Azul e Branco** *(Nuvem Celeste)*
  - 💛 **Amarelo Claro** *(Solzinho Pastel)*

---

## 🛠️ Tecnologias

- **Flutter & Dart** (Android e iOS)
- `flutter_local_notifications` + `timezone` + `flutter_timezone` — agendamento recorrente de alarmes e notificações no fuso local
- `audioplayers` — toque melódico contínuo na tela de alarme
- `shared_preferences` — persistência local de remédios, histórico de doses, perfil e tema
- `google_fonts` (**Fredoka** + **Nunito**) — tipografia arredondada e leve
- `intl` — formatação de datas em `pt_BR`

---

## 📁 Estrutura do Projeto

```text
lib/
├── domain/models/          # Modelo de remédio, status das doses e horários
├── data/
│   ├── repositories/       # Orquestração entre armazenamento local e alarmes
│   └── services/           # SharedPreferences, notificações/alarmes e áudio
└── ui/
    ├── core/               # 6 paletas dinâmicas, mascote e seletor de temas
    └── features/
        ├── onboarding/     # Fluxo inicial de configuração em 3 passos
        └── medications/    # Calendário, Alarmes, Alarme Tocando e Formulário
```

---

## 🚀 Como rodar localmente

```bash
# 1. Instalar dependências
flutter pub get

# 2. Rodar testes e análise estática
flutter analyze
flutter test

# 3. Executar no emulador ou celular conectado (Android / iOS)
flutter run
```

> **Dica para Android (Xiaomi / HyperOS):** para garantir que o alarme toque mesmo com o app fechado, libere *Economia de bateria → Sem restrições* e *Início automático em segundo plano* nas configurações do app no celular.
