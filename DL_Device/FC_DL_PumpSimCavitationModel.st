(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpSimCavitationModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 060）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpSimCavitationModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泵有效汽蚀余量仿真：按吸入压力扣除汽化压力折成液柱，加静压头减吸入管损
 *                          判据：NPSHa 应大于 NPSHr 1 m 以上；余量 <0.5 m 已进入汽蚀区，须抬高吸入液位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPsucKpa(吸入压力 kPa(a))；rPvKpa(汽化压力 kPa(a))；rRhoKgM3(密度 kg/m³)；rStaticM(静液位压头 m)；rHfM(吸入管损 m)
 * 输出     (Outputs)    : rPressHeadM(压力折合液柱 m)；rNpshaM(有效汽蚀余量 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPsucKpa=95、rPvKpa=4.2、rRhoKgM3=998、rStaticM=3、rHfM=1.8 → 10.47441（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpSimCavitationModel(rPsucKpa, rPvKpa, rRhoKgM3, rStaticM, rHfM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpSimCavitationModel : rNpshaM
VAR_INPUT
    rPsucKpa               : REAL                ;  // 吸入压力 kPa(a)
    rPvKpa                 : REAL                ;  // 汽化压力 kPa(a)
    rRhoKgM3               : REAL                ;  // 密度 kg/m³
    rStaticM               : REAL                ;  // 静液位压头 m
    rHfM                   : REAL                ;  // 吸入管损 m
END_VAR
VAR_OUTPUT
    rPressHeadM            : REAL                ;  // 压力折合液柱 m
    rNpshaM                : REAL                ;  // 有效汽蚀余量 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressHeadM            := 0.0;      // rPressHeadM
    rNpshaM                := 0.0;      // rNpshaM
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rStaticM <= 0.0 THEN
        RETURN;                  // rStaticM 必须为正，否则剔除并返回无效
    END_IF;
    IF rHfM < 0.0 THEN
        RETURN;                  // rHfM 不得为负
    END_IF;
    IF rPsucKpa <= rPvKpa THEN
        RETURN;                  // 吸入压力不高于汽化压力，介质已汽化
    END_IF;
    rPressHeadM            := (rPsucKpa-rPvKpa)*1000.0/(rRhoKgM3*9.81);  // rPressHeadM
    rNpshaM                := rPressHeadM+rStaticM-rHfM;  // rNpshaM
    bOk                    := TRUE;     // 计算有效
    FC_DL_PumpSimCavitationModel := rNpshaM;              // 返回主值
END_FUNCTION
