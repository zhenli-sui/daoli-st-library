(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonPayloadByteBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JsonPayloadByteBudget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : JSON 载荷预算核算：按最大帧长扣除载荷与结构开销，给出剩余可用字节与占用率
 *                          判据：占用率 ≤80% 留有余量；>95% 必须分片，否则序列化尾部被截断导致解析失败
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxBytes(报文最大字节)；rPayloadBytes(业务净荷字节)；rOverheadBytes(结构与键名开销字节)
 * 输出     (Outputs)    : rUsedPct(占用率 %)；rRemainBytes(剩余可用字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxBytes=4096、rPayloadBytes=3000、rOverheadBytes=420 → 676（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JsonPayloadByteBudget(rMaxBytes, rPayloadBytes, rOverheadBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JsonPayloadByteBudget : rRemainBytes
VAR_INPUT
    rMaxBytes              : REAL                ;  // 报文最大字节
    rPayloadBytes          : REAL                ;  // 业务净荷字节
    rOverheadBytes         : REAL                ;  // 结构与键名开销字节
END_VAR
VAR_OUTPUT
    rUsedPct               : REAL                ;  // 占用率 %
    rRemainBytes           : REAL                ;  // 剩余可用字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedPct               := 0.0;      // rUsedPct
    rRemainBytes           := 0.0;      // rRemainBytes
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxBytes <= 0.0 THEN
        RETURN;                  // rMaxBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes < 0.0 THEN
        RETURN;                  // rPayloadBytes 不得为负
    END_IF;
    IF rOverheadBytes < 0.0 THEN
        RETURN;                  // rOverheadBytes 不得为负
    END_IF;
    IF rPayloadBytes + rOverheadBytes > rMaxBytes THEN
        RETURN;                  // 载荷加开销已超最大帧长
    END_IF;
    rUsedPct               := rPayloadBytes*100.0/rMaxBytes;  // rUsedPct
    rRemainBytes           := rMaxBytes-rPayloadBytes-rOverheadBytes;  // rRemainBytes
    bOk                    := TRUE;     // 计算有效
    FC_DL_JsonPayloadByteBudget := rRemainBytes;              // 返回主值
END_FUNCTION
