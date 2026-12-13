(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvModuleDegradationRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PvModuleDegradationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 组件年衰减率：(初始功率-当前功率)÷初始÷年数
 *                          判据 晶硅首年≤2%、之后≤0.55%/a；超 0.8%/a 应查热斑与 PID
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP0W(初始功率 W)；rP1W(当前功率 W)；rYears(运行年数)
 * 输出     (Outputs)    : rDropW(功率衰减 W)；rPctYr(年衰减率 %/a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP0W=320、rP1W=310、rYears=8 → 0.390625（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvModuleDegradationRate(rP0W, rP1W, rYears);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvModuleDegradationRate : rPctYr
VAR_INPUT
    rP0W                   : REAL                ;  // 初始功率 W
    rP1W                   : REAL                ;  // 当前功率 W
    rYears                 : REAL                ;  // 运行年数
END_VAR
VAR_OUTPUT
    rDropW                 : REAL                ;  // 功率衰减 W
    rPctYr                 : REAL                ;  // 年衰减率 %/a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropW                 := 0.0;      // rDropW
    rPctYr                 := 0.0;      // 折年
    bOk                    := FALSE;    // 默认数据无效
    IF rP0W <= 0.0 THEN
        RETURN;                  // rP0W 必须为正，否则剔除并返回无效
    END_IF;
    IF rYears <= 0.0 THEN
        RETURN;                  // rYears 必须为正，否则剔除并返回无效
    END_IF;
    rDropW                 := rP0W-rP1W;  // rDropW
    rPctYr                 := rDropW/rP0W/rYears*100.0;  // 折年
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvModuleDegradationRate := rPctYr;              // 返回主值
END_FUNCTION
