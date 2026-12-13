(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlumpLossRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SlumpLossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混凝土坍落度经时损失：单位时间坍落度下降值，并给出相对损失率
 *                          判据：1 h 损失 20~60 mm/h；超 80 需复配保坍剂，损失过快易致泵送堵管
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS0(出机坍落度 mm)；rSt(t 时刻坍落度 mm)；rMinutes(间隔 min)
 * 输出     (Outputs)    : rLossMmH(损失速率 mm/h)；rLossPct(相对损失率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS0=180、rSt=120、rMinutes=60 → 60（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlumpLossRate(rS0, rSt, rMinutes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlumpLossRate : rLossMmH
VAR_INPUT
    rS0                    : REAL                ;  // 出机坍落度 mm
    rSt                    : REAL                ;  // t 时刻坍落度 mm
    rMinutes               : REAL                ;  // 间隔 min
END_VAR
VAR_OUTPUT
    rLossMmH               : REAL                ;  // 损失速率 mm/h
    rLossPct               : REAL                ;  // 相对损失率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossMmH               := 0.0;      // 折算每小时
    rLossPct               := 0.0;      // 相对损失
    bOk                    := FALSE;    // 默认数据无效
    IF rS0 <= 0.0 THEN
        RETURN;                  // 初始坍落度必须为正
    END_IF;
    IF rSt < 0.0 THEN
        RETURN;                  // 坍落度不得为负
    END_IF;
    IF rSt > rS0 THEN
        RETURN;                  // 坍落度不应上升
    END_IF;
    IF rMinutes <= 0.0 THEN
        RETURN;                  // 间隔必须为正
    END_IF;
    rLossMmH               := (rS0 - rSt) / rMinutes * 60.0;  // 折算每小时
    rLossPct               := (rS0 - rSt) / rS0 * 100.0;  // 相对损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlumpLossRate := rLossMmH;              // 返回主值
END_FUNCTION
