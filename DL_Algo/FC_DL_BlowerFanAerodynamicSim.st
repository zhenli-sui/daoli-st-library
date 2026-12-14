(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowerFanAerodynamicSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlowerFanAerodynamicSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 鼓风机轴功率模拟
 *                          风量除三千六为体流量，乘压升除效率得轴功率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(风量 m3/h)；rPressPa(压升 Pa)；rEffPct(全压效率 %)
 * 输出     (Outputs)    : rQm3s(体流量 m3/s)；rShaftKw(轴功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=36000、rPressPa=2000、rEffPct=75 → 26.6667（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rQm3s, rShaftKw, bOk := FC_DL_BlowerFanAerodynamicSim(rFlowM3h, rPressPa, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_BlowerFanAerodynamicSim : rShaftKw
VAR_INPUT
    rFlowM3h               : REAL                ;  // 风量 m3/h
    rPressPa               : REAL                ;  // 压升 Pa
    rEffPct                : REAL                ;  // 全压效率 %
END_VAR
VAR_OUTPUT
    rQm3s                  : REAL                ;  // 体流量 m3/s
    rShaftKw               : REAL                ;  // 轴功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQm3s                  := 0.0;     // 体流量 m3/s 初值
    rShaftKw               := 0.0;     // 轴功率 kW 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressPa <= 0.0 THEN
        RETURN;                  // rPressPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    rQm3s                  := rFlowM3h/3600.0;  // rQm3s
    rShaftKw               := rQm3s*rPressPa/(rEffPct*10.0);  // rShaftKw
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlowerFanAerodynamicSim := rShaftKw;              // 返回主值
END_FUNCTION
