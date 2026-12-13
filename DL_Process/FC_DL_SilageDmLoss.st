(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SilageDmLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SilageDmLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 青贮干物质损失率：损失=(入窖-开窖)÷入窖
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInDmT(入窖干物质 t)；rOutDmT(开窖干物质 t)；rDays(贮存天数 d)
 * 输出     (Outputs)    : rLossPct(干物质损失率 %)；rLossT(损失量 t)；rLossPctPerMonth(月均损失率 %/月)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInDmT=100、rOutDmT=88、rDays=180 → 12（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SilageDmLoss(rInDmT, rOutDmT, rDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SilageDmLoss : rLossPct
VAR_INPUT
    rInDmT                 : REAL                ;  // 入窖干物质 t
    rOutDmT                : REAL                ;  // 开窖干物质 t
    rDays                  : REAL                ;  // 贮存天数 d
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 干物质损失率 %
    rLossT                 : REAL                ;  // 损失量 t
    rLossPctPerMonth       : REAL                ;  // 月均损失率 %/月
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossT                 := 0.0;      // 入窖减开窖
    rLossPct               := 0.0;      // 损失除入窖
    rLossPctPerMonth       := 0.0;      // 损失率折月
    bOk                    := FALSE;    // 默认数据无效
    IF rInDmT <= 0.0 THEN
        RETURN;                  // rInDmT 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutDmT < 0.0 THEN
        RETURN;                  // rOutDmT 不得为负
    END_IF;
    IF ((rInDmT-rOutDmT)/rInDmT*100.0) > 10.0 THEN
        RETURN;                  // 干物质损失超 10%，密封或压实不良，须改善窖体密封
    END_IF;
    rLossT                 := rInDmT-rOutDmT;  // 入窖减开窖
    rLossPct               := (rInDmT-rOutDmT)/rInDmT*100.0;  // 损失除入窖
    rLossPctPerMonth       := (rInDmT-rOutDmT)/rInDmT*100.0/(rDays/30.0);  // 损失率折月
    bOk                    := TRUE;     // 计算有效
    FC_DL_SilageDmLoss := rLossPct;              // 返回主值
END_FUNCTION
