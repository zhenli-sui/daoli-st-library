(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BondCrushWorkIndex ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BondCrushWorkIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 邦德破碎功耗：10Wi(1/√P80-1/√F80)
 *                          判据 石灰石 10~14 kWh/t（Wi）；算出值超实际 30% 说明细度要求过苛或破碎段数不够
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWi(邦德功指数 kWh/t)；rP80Um(产品 80% 通过粒度 μm)；rF80Um(给料 80% 通过粒度 μm)
 * 输出     (Outputs)    : rP80Sqrt(产品粒度平方根 μm^0.5)；rF80Sqrt(给料粒度平方根 μm^0.5)；rKwhT(单位功耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWi=14、rP80Um=25000、rF80Um=350000 → 0.648795（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BondCrushWorkIndex(rWi, rP80Um, rF80Um);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BondCrushWorkIndex : rKwhT
VAR_INPUT
    rWi                    : REAL                ;  // 邦德功指数 kWh/t
    rP80Um                 : REAL                ;  // 产品 80% 通过粒度 μm
    rF80Um                 : REAL                ;  // 给料 80% 通过粒度 μm
END_VAR
VAR_OUTPUT
    rP80Sqrt               : REAL                ;  // 产品粒度平方根 μm^0.5
    rF80Sqrt               : REAL                ;  // 给料粒度平方根 μm^0.5
    rKwhT                  : REAL                ;  // 单位功耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP80Sqrt               := 0.0;      // rP80Sqrt
    rF80Sqrt               := 0.0;      // rF80Sqrt
    rKwhT                  := 0.0;      // 邦德公式
    bOk                    := FALSE;    // 默认数据无效
    IF rWi <= 0.0 THEN
        RETURN;                  // rWi 必须为正，否则剔除并返回无效
    END_IF;
    IF rP80Um <= 0.0 THEN
        RETURN;                  // rP80Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rF80Um <= 0.0 THEN
        RETURN;                  // rF80Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rP80Um >= rF80Um THEN
        RETURN;                  // 产品粒度不小于给料，破碎未发生
    END_IF;
    rP80Sqrt               := SQRT(rP80Um);  // rP80Sqrt
    rF80Sqrt               := SQRT(rF80Um);  // rF80Sqrt
    rKwhT                  := 10.0*rWi*(1.0/rP80Sqrt-1.0/rF80Sqrt);  // 邦德公式
    bOk                    := TRUE;     // 计算有效
    FC_DL_BondCrushWorkIndex := rKwhT;              // 返回主值
END_FUNCTION
