/// Um músculo que descansaria pouco com os treinos nos dias que a pessoa
/// escolheu. É só um aviso: quem decide é ela.
enum ConflitoOrdem: Equatable {
    /// Um treino que repete o que foi treinado hoje ou ontem.
    case recente(Treino, MusculosRepetidos)
    /// Dois treinos em dias seguidos.
    case seguidos(Treino, Treino, [Musculo])
}
