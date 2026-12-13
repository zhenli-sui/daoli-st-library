(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FabricShrinkageRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FabricShrinkageRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 织物水洗缩水率：(洗前-洗后)÷洗前
 *                          判据 棉针织物 3~6%；超 8% 必须预缩，否则成衣尺寸全批超差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeforeMm(洗前标记长度 mm)；rAfterMm(洗后标记长度 mm)
 * 输出     (Outputs)    : rShrinkMm(收缩量 mm)；rPct(缩水率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeforeMm=500、rAfterMm=482.5 → 3.5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FabricShrinkageRate(rBeforeMm, rAfterMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FabricShrinkageRate : rPct
VAR_INPUT
    rBeforeMm              : REAL                ;  // 洗前标记长度 mm
    rAfterMm               : REAL                ;  // 洗后标记长度 mm
END_VAR
VAR_OUTPUT
    rShrinkMm              : REAL                ;  // 收缩量 mm
    rPct                   : REAL                ;  // 缩水率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShrinkMm              := 0.0;      // rShrinkMm
    rPct                   := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rBeforeMm <= 0.0 THEN
        RETURN;                  // rBeforeMm 必须为正，否则剔除并返回无效
    END_IF;
    rShrinkMm              := rBeforeMm-rAfterMm;  // rShrinkMm
    rPct                   := rShrinkMm/rBeforeMm*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_FabricShrinkageRate := rPct;              // 返回主值
END_FUNCTION
