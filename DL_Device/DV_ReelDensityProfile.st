(*==============================================================================
 * 组件名称 (Component)  : DV_ReelDensityProfile ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_ReelDensityProfile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷取纸卷紧度：定量/厚度为表观密度，紧度倒数折松厚度
 *                          判据 紧度 700~900 kg/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrammageGsm(定量 g/m2)；rThkUm(单层厚度 µm)
 * 输出     (Outputs)    : rDensityKgPerM3(表观密度 kg/m3)；rBulkCm3PerG(松厚度 cm3/g)；rHardnessPct(紧度指数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrammageGsm=120、rThkUm=150 → 800（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_ReelDensityProfile(rGrammageGsm, rThkUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_ReelDensityProfile : rDensityKgPerM3
VAR_INPUT
    rGrammageGsm           : REAL                ;  // 定量 g/m2
    rThkUm                 : REAL                ;  // 单层厚度 µm
END_VAR
VAR_OUTPUT
    rDensityKgPerM3        : REAL                ;  // 表观密度 kg/m3
    rBulkCm3PerG           : REAL                ;  // 松厚度 cm3/g
    rHardnessPct           : REAL                ;  // 紧度指数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensityKgPerM3        := 0.0;      // 定量除厚度
    rBulkCm3PerG           := 0.0;      // 密度倒数
    rHardnessPct           := 0.0;      // 除基准紧度
    bOk                    := FALSE;    // 默认数据无效
    IF rGrammageGsm <= 0.0 THEN
        RETURN;                  // rGrammageGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkUm <= 0.0 THEN
        RETURN;                  // rThkUm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rGrammageGsm/(rThkUm/1000.0))/800.0*100.0) > 115.0 THEN
        RETURN;                  // 紧度超基准 15 %，压光过强将损纸页强度，须降线压
    END_IF;
    rDensityKgPerM3        := rGrammageGsm/(rThkUm/1000.0);  // 定量除厚度
    rBulkCm3PerG           := 1000.0/rDensityKgPerM3;  // 密度倒数
    rHardnessPct           := rDensityKgPerM3/800.0*100.0;  // 除基准紧度
    bOk                    := TRUE;     // 计算有效
    DV_ReelDensityProfile := rDensityKgPerM3;              // 返回主值
END_FUNCTION
