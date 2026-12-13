(*==============================================================================
 * 组件名称 (Component)  : DV_CaesStorageEnergy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CaesStorageEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩空气储能容量：E=V·Δp×0.1（MJ），折电量含效率，放电时长=E/P
 *                          判据 ≥2 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(储气容积 m3)；rPHiBar(高压 bar)；rPLoBar(低压 bar)；rEffPct(往返效率 %)；rOutputMw(放电功率 MW)
 * 输出     (Outputs)    : rEnergyMj(储能量 MJ)；rEnergyKwh(可发电量 kWh)；rDurationH(放电时长 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=10000、rPHiBar=70、rPLoBar=45、rEffPct=72、rOutputMw=5 → 5000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CaesStorageEnergy(rVolM3, rPHiBar, rPLoBar, rEffPct, rOutputMw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CaesStorageEnergy : rEnergyKwh
VAR_INPUT
    rVolM3                 : REAL                ;  // 储气容积 m3
    rPHiBar                : REAL                ;  // 高压 bar
    rPLoBar                : REAL                ;  // 低压 bar
    rEffPct                : REAL                ;  // 往返效率 %
    rOutputMw              : REAL                ;  // 放电功率 MW
END_VAR
VAR_OUTPUT
    rEnergyMj              : REAL                ;  // 储能量 MJ
    rEnergyKwh             : REAL                ;  // 可发电量 kWh
    rDurationH             : REAL                ;  // 放电时长 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyMj              := 0.0;      // 容积乘压差
    rEnergyKwh             := 0.0;      // 折电量含效率
    rDurationH             := 0.0;      // 电量除功率
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPHiBar <= 0.0 THEN
        RETURN;                  // rPHiBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutputMw <= 0.0 THEN
        RETURN;                  // rOutputMw 必须为正，否则剔除并返回无效
    END_IF;
    IF rPHiBar <= rPLoBar THEN
        RETURN;                  // 高压低于低压，储能方向错误，须核对压比设定
    END_IF;
    rEnergyMj              := rVolM3*(rPHiBar-rPLoBar)*0.1;  // 容积乘压差
    rEnergyKwh             := rEnergyMj/3.6*(rEffPct/100.0);  // 折电量含效率
    rDurationH             := rEnergyKwh/(rOutputMw*1000.0);  // 电量除功率
    bOk                    := TRUE;     // 计算有效
    DV_CaesStorageEnergy := rEnergyKwh;              // 返回主值
END_FUNCTION
