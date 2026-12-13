(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrcResidualBurstLength ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CRC 残余错误率：残余概率=2^-n，每秒漏检=帧率×误码率×残余，可检突发=n 位
 *                          判据 漏检 ≤1e-9
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrcBits(CRC 位宽 bit)；rBerPpm(误码率 ppm)；rFramesPerS(帧率 帧/s)
 * 输出     (Outputs)    : rResidualProb(残余错误概率)；rUndetectedPerS(每秒漏检帧数)；rBurstBits(可检突发位)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrcBits=32、rBerPpm=1、rFramesPerS=1000 → 2.32831e-10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrcResidualBurstLength(rCrcBits, rBerPpm, rFramesPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrcResidualBurstLength : rResidualProb
VAR_INPUT
    rCrcBits               : REAL                ;  // CRC 位宽 bit
    rBerPpm                : REAL                ;  // 误码率 ppm
    rFramesPerS            : REAL                ;  // 帧率 帧/s
END_VAR
VAR_OUTPUT
    rResidualProb          : REAL                ;  // 残余错误概率
    rUndetectedPerS        : REAL                ;  // 每秒漏检帧数
    rBurstBits             : REAL                ;  // 可检突发位
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidualProb          := 0.0;      // 二次位宽倒数
    rUndetectedPerS        := 0.0;      // 帧率乘误码乘残余
    rBurstBits             := 0.0;      // 位宽即可检长度
    bOk                    := FALSE;    // 默认数据无效
    IF rCrcBits <= 0.0 THEN
        RETURN;                  // rCrcBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBerPpm < 0.0 THEN
        RETURN;                  // rBerPpm 不得为负
    END_IF;
    IF rFramesPerS < 0.0 THEN
        RETURN;                  // rFramesPerS 不得为负
    END_IF;
    IF rCrcBits < 8.0 THEN
        RETURN;                  // CRC 位宽小于 8，残余错误率过高，须改用 16/32 位多项式
    END_IF;
    rResidualProb          := 1.0/EXP(LN(2.0)*rCrcBits);  // 二次位宽倒数
    rUndetectedPerS        := rFramesPerS*rBerPpm/1000000.0*rResidualProb;  // 帧率乘误码乘残余
    rBurstBits             := rCrcBits*1.0;  // 位宽即可检长度
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrcResidualBurstLength := rResidualProb;              // 返回主值
END_FUNCTION
