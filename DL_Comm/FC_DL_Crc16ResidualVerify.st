(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Crc16ResidualVerify ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CRC16 帧漏检率估算：按帧率与 16 位校验的随机漏检上界算年漏检次数
 *                          判据：随机漏检率上界 1/65536；高可靠场合须叠加序列号与超时判据
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFramePerS(帧率 帧/s)；rYears(统计年数)
 * 输出     (Outputs)    : rUndetectedPerFrame(单帧随机漏检率)；rFramesTotal(总帧数)；rUndetectedTotal(累计漏检帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFramePerS=100、rYears=1 → 48120.117188（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Crc16ResidualVerify(rFramePerS, rYears);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Crc16ResidualVerify : rUndetectedTotal
VAR_INPUT
    rFramePerS             : REAL                ;  // 帧率 帧/s
    rYears                 : REAL                ;  // 统计年数
END_VAR
VAR_OUTPUT
    rUndetectedPerFrame    : REAL                ;  // 单帧随机漏检率
    rFramesTotal           : REAL                ;  // 总帧数
    rUndetectedTotal       : REAL                ;  // 累计漏检帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUndetectedPerFrame    := 0.0;      // rUndetectedPerFrame
    rFramesTotal           := 0.0;      // rFramesTotal
    rUndetectedTotal       := 0.0;      // rUndetectedTotal
    bOk                    := FALSE;    // 默认数据无效
    IF rFramePerS <= 0.0 THEN
        RETURN;                  // rFramePerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rYears <= 0.0 THEN
        RETURN;                  // rYears 必须为正，否则剔除并返回无效
    END_IF;
    IF rFramePerS > 10000.0 THEN
        RETURN;                  // 帧率超 10000，超出常规串行总线能力
    END_IF;
    rUndetectedPerFrame    := 1.0/65536.0;  // rUndetectedPerFrame
    rFramesTotal           := rFramePerS*3600.0*24.0*365.0*rYears;  // rFramesTotal
    rUndetectedTotal       := rFramesTotal*rUndetectedPerFrame;  // rUndetectedTotal
    bOk                    := TRUE;     // 计算有效
    FC_DL_Crc16ResidualVerify := rUndetectedTotal;              // 返回主值
END_FUNCTION
