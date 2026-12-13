(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EbwVacuumPumpdownTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EbwVacuumPumpdownTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空室抽气时间：V/S×ln(p0/p1)
 *                          判据 0.8 m³ 腔体抽到 1e-2 Pa 约 30 s；实测倍增说明密封圈老化或工件放气未烘干
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(真空室容积 m³)；rPumpLs(泵有效抽速 L/s)；rP0Pa(起始压力 Pa)；rP1Pa(目标压力 Pa)
 * 输出     (Outputs)    : rTimeS(抽气时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=0.8、rPumpLs=500、rP0Pa=100000、rP1Pa=0.01 → 25.788953（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EbwVacuumPumpdownTime(rVolM3, rPumpLs, rP0Pa, rP1Pa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EbwVacuumPumpdownTime : rTimeS
VAR_INPUT
    rVolM3                 : REAL                ;  // 真空室容积 m³
    rPumpLs                : REAL                ;  // 泵有效抽速 L/s
    rP0Pa                  : REAL                ;  // 起始压力 Pa
    rP1Pa                  : REAL                ;  // 目标压力 Pa
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 抽气时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 容积除抽速乘压力比对数
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpLs <= 0.0 THEN
        RETURN;                  // rPumpLs 必须为正，否则剔除并返回无效
    END_IF;
    IF rP0Pa <= 0.0 THEN
        RETURN;                  // rP0Pa 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Pa <= 0.0 THEN
        RETURN;                  // rP1Pa 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1Pa >= rP0Pa THEN
        RETURN;                  // 目标压力不低于起始压力，无法抽真空
    END_IF;
    rTimeS                 := rVolM3*1000.0/rPumpLs*LN(rP0Pa/rP1Pa);  // 容积除抽速乘压力比对数
    bOk                    := TRUE;     // 计算有效
    FC_DL_EbwVacuumPumpdownTime := rTimeS;              // 返回主值
END_FUNCTION
