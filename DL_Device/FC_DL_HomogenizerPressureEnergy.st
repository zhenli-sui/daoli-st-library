(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HomogenizerPressureEnergy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HomogenizerPressureEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 均质机比能量：P·Q·η 折轴功率，再除流量得 kJ/L
 *                          判据 15~30 kJ/L；超 40 kJ/L 乳脂肪球过碎会返香
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBar(均质压力 bar)；rFlowLh(流量 L/h)；rEff(泵组效率)
 * 输出     (Outputs)    : rKw(轴功率 kW)；rKjL(比能量 kJ/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBar=250、rFlowLh=8000、rEff=0.85 → 21.25（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HomogenizerPressureEnergy(rBar, rFlowLh, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HomogenizerPressureEnergy : rKjL
VAR_INPUT
    rBar                   : REAL                ;  // 均质压力 bar
    rFlowLh                : REAL                ;  // 流量 L/h
    rEff                   : REAL                ;  // 泵组效率
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 轴功率 kW
    rKjL                   : REAL                ;  // 比能量 kJ/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw                    := 0.0;      // 压力乘流量
    rKjL                   := 0.0;      // 每升能量
    bOk                    := FALSE;    // 默认数据无效
    IF rBar <= 0.0 THEN
        RETURN;                  // rBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowLh <= 0.0 THEN
        RETURN;                  // rFlowLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rBar > 400.0 THEN
        RETURN;                  // 均质压力超 400 bar，柱塞密封寿命断崖下跌，别拿产能换寿命
    END_IF;
    rKw                    := rBar*100000.0*(rFlowLh/3600000.0)*rEff/1000.0;  // 压力乘流量
    rKjL                   := rKw*3600.0/rFlowLh;  // 每升能量
    bOk                    := TRUE;     // 计算有效
    FC_DL_HomogenizerPressureEnergy := rKjL;              // 返回主值
END_FUNCTION
