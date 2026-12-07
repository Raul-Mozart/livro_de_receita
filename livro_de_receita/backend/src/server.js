// Inicia o servidor do assistente de receitas
const config = require('./config');
const { app } = require('./app');
const { resolveProvider } = require('./providers');

// Só no próprio PC por padrão (o celular chega por `adb reverse`); HOST=0.0.0.0 abre para a rede
const host = process.env.HOST || '127.0.0.1';

app.listen(config.port, host, () => {
  console.log(`Assistente de receitas ouvindo em ${host}:${config.port} (IA: ${resolveProvider() || 'nenhuma'})`);
  if (!config.appToken) {
    console.warn(
      'ATENÇÃO: ASSISTANT_APP_TOKEN não está definido. Qualquer pessoa com a URL pode usar o assistente e gastar a cota da chave.',
    );
  }
});
