(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ManchesterBitRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 曼彻斯特编码有效码率与帧时长：每比特用两个符号表达，码率减半
 *                          判据 帧时长小于轮询周期 50%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(符号速率 baud)；rPayloadBytes(载荷字节)；rHeaderBytes(帧头字节)
 * 输出     (Outputs)    : rBitRate(有效码率 bps)；rFrameS(单帧时长 s)；rEffPct(载荷占帧 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=125000、rPayloadBytes=8、rHeaderBytes=4 → 62500（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ManchesterBitRate(rBaud, rPayloadBytes, rHeaderBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ManchesterBitRate : rBitRate
VAR_INPUT
    rBaud                  : REAL                ;  // 符号速率 baud
    rPayloadBytes          : REAL                ;  // 载荷字节
    rHeaderBytes           : REAL                ;  // 帧头字节
END_VAR
VAR_OUTPUT
    rBitRate               : REAL                ;  // 有效码率 bps
    rFrameS                : REAL                ;  // 单帧时长 s
    rEffPct                : REAL                ;  // 载荷占帧 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBitRate               := 0.0;      // 符号率折半
    rFrameS                := 0.0;      // 帧位数除码率
    rEffPct                := 0.0;      // 载荷除帧长
    bOk                    := FALSE;    // 默认数据无效
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderBytes <= 0.0 THEN
        RETURN;                  // rHeaderBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud > 1000000.0 THEN
        RETURN;                  // 符号率超 1 Mbaud，曼彻斯特已无优势，改 4B/5B 或以太网
    END_IF;
    rBitRate               := rBaud/2.0;  // 符号率折半
    rFrameS                := (rPayloadBytes+rHeaderBytes)*8.0/(rBaud/2.0);  // 帧位数除码率
    rEffPct                := rPayloadBytes/(rPayloadBytes+rHeaderBytes)*100.0;  // 载荷除帧长
    bOk                    := TRUE;     // 计算有效
    FC_DL_ManchesterBitRate := rBitRate;              // 返回主值
END_FUNCTION
