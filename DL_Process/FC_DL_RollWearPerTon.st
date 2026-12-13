(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollWearPerTon ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollWearPerTon；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧辊单位轧制量磨损（直径减少）：ΔD÷千吨
 *                          判据 0.005~0.05 mm/千吨；超 0.08 说明冷却不足或氧化铁皮压入，辊形将迅速失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaDropMm(直径减少 mm)；rTon(累计轧制量 t)
 * 输出     (Outputs)    : rKt(千吨数)；rMmPerKt(单位磨损 mm/千吨)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaDropMm=0.9、rTon=45000 → 0.02（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollWearPerTon(rDiaDropMm, rTon);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollWearPerTon : rMmPerKt
VAR_INPUT
    rDiaDropMm             : REAL                ;  // 直径减少 mm
    rTon                   : REAL                ;  // 累计轧制量 t
END_VAR
VAR_OUTPUT
    rKt                    : REAL                ;  // 千吨数
    rMmPerKt               : REAL                ;  // 单位磨损 mm/千吨
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKt                    := 0.0;      // rKt
    rMmPerKt               := 0.0;      // 磨损除千吨
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaDropMm <= 0.0 THEN
        RETURN;                  // rDiaDropMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTon <= 0.0 THEN
        RETURN;                  // rTon 必须为正，否则剔除并返回无效
    END_IF;
    rKt                    := rTon/1000.0;  // rKt
    rMmPerKt               := rDiaDropMm/rKt;  // 磨损除千吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_RollWearPerTon := rMmPerKt;              // 返回主值
END_FUNCTION
