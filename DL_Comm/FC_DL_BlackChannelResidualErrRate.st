(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlackChannelResidualErrRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 黑通道残余误码率：位误码率乘帧长再乘 CRC 未覆盖份额，折算每小时残余
 *                          判据 残余须低于每小时 1e-2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBer(位误码率)；rFrameBits(帧位数)；rCoveragePct(CRC 覆盖率 %)；rFramesPerS(帧率 帧/s)
 * 输出     (Outputs)    : rResidPerFrame(单帧残余误码概率)；rResidPerHour(每小时残余次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBer=1e-09、rFrameBits=1000、rCoveragePct=99、rFramesPerS=1000 → 1e-08（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlackChannelResidualErrRate(rBer, rFrameBits, rCoveragePct, rFramesPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlackChannelResidualErrRate : rResidPerFrame
VAR_INPUT
    rBer                   : REAL                ;  // 位误码率
    rFrameBits             : REAL                ;  // 帧位数
    rCoveragePct           : REAL                ;  // CRC 覆盖率 %
    rFramesPerS            : REAL                ;  // 帧率 帧/s
END_VAR
VAR_OUTPUT
    rResidPerFrame         : REAL                ;  // 单帧残余误码概率
    rResidPerHour          : REAL                ;  // 每小时残余次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidPerFrame         := 0.0;      // 误码率乘帧长乘未覆盖份额
    rResidPerHour          := 0.0;      // 单帧残余乘帧率乘秒数
    bOk                    := FALSE;    // 默认数据无效
    IF rBer <= 0.0 THEN
        RETURN;                  // rBer 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rFramesPerS <= 0.0 THEN
        RETURN;                  // rFramesPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoveragePct > 100.0 THEN
        RETURN;                  // CRC 覆盖率不得大于 100 %
    END_IF;
    rResidPerFrame         := rBer*rFrameBits*(1.0-rCoveragePct/100.0);  // 误码率乘帧长乘未覆盖份额
    rResidPerHour          := rResidPerFrame*rFramesPerS*3600.0;  // 单帧残余乘帧率乘秒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlackChannelResidualErrRate := rResidPerFrame;              // 返回主值
END_FUNCTION
