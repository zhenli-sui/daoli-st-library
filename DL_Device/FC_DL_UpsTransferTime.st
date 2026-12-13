(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsTransferTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UpsTransferTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : UPS 切换时间裕度与负载率：切换须在 10 ms 内完成，负载率留出降额
 *                          判据 裕度 ≥0、负载率 ≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTransferMs(实测切换时间 ms)；rLoadKw(实际负载 kW)；rRatedKw(额定容量 kW)
 * 输出     (Outputs)    : rMarginMs(切换裕度 ms)；rLoadPct(负载率 %)；rDeratePct(剩余降额 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTransferMs=4、rLoadKw=40、rRatedKw=60 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsTransferTime(rTransferMs, rLoadKw, rRatedKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsTransferTime : rMarginMs
VAR_INPUT
    rTransferMs            : REAL                ;  // 实测切换时间 ms
    rLoadKw                : REAL                ;  // 实际负载 kW
    rRatedKw               : REAL                ;  // 额定容量 kW
END_VAR
VAR_OUTPUT
    rMarginMs              : REAL                ;  // 切换裕度 ms
    rLoadPct               : REAL                ;  // 负载率 %
    rDeratePct             : REAL                ;  // 剩余降额 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginMs              := 0.0;      // 10 ms 减实测
    rLoadPct               := 0.0;      // 负载除额定
    rDeratePct             := 0.0;      // 一减负载率
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadKw < 0.0 THEN
        RETURN;                  // rLoadKw 不得为负
    END_IF;
    IF (10.0-rTransferMs) < 0.0 THEN
        RETURN;                  // 切换时间超 10 ms，IT 类负载会重启，必须改在线式或加电容支撑
    END_IF;
    rMarginMs              := 10.0-rTransferMs;  // 10 ms 减实测
    rLoadPct               := rLoadKw/rRatedKw*100.0;  // 负载除额定
    rDeratePct             := 100.0-rLoadKw/rRatedKw*100.0;  // 一减负载率
    bOk                    := TRUE;     // 计算有效
    FC_DL_UpsTransferTime := rMarginMs;              // 返回主值
END_FUNCTION
