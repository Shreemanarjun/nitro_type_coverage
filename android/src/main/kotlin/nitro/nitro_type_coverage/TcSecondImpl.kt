package nitro.nitro_type_coverage

import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.receiveAsFlow
import nitro.tc_second_module.HybridTcSecondSpec
import nitro.tc_shared_module.TcSharedKind
import nitro.tc_shared_module.TcSharedTag
import nitro.tc_shared_module.TcSharedVec

// §87: the second module (Kotlin on Android), on the shared types.
class TcSecondImpl : HybridTcSecondSpec {
    private val vecChannel = Channel<TcSharedVec>(Channel.UNLIMITED)

    override fun addVec(a: TcSharedVec, b: TcSharedVec) = TcSharedVec(a.x + b.x, a.y + b.y)
    override fun nextKind(kind: TcSharedKind) = TcSharedKind.values()[(kind.ordinal + 1) % 3]
    override fun bumpTag(tag: TcSharedTag) = TcSharedTag(tag.name, tag.weight + 1, tag.codes.reversed())
    override suspend fun bumpTagAsync(tag: TcSharedTag) = bumpTag(tag)
    override fun emitVecs(count: Long) {
        for (i in 0 until count) vecChannel.trySend(TcSharedVec(i.toDouble(), -i.toDouble()))
    }
    override val moduleId: Long get() = 2L
    override val vecs: Flow<TcSharedVec> = vecChannel.receiveAsFlow()
}
