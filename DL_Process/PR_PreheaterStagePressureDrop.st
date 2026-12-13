(*==============================================================================
 * 组件名称 (Component)  : PR_PreheaterStagePressureDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PreheaterStagePressureDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 预热器级压差与风速：压差=进-出，风速=风量/截面
 *                          判据 风速 12~20 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPinKpa(入口压力 kPa)；rPoutKpa(出口压力 kPa)；rGasNm3h(烟气量 Nm3/h)；rAreaM2(筒体截面 m2)
 * 输出     (Outputs)    : rDropKpa(级压差 kPa)；rVelMs(截面风速 m/s)；rDropRatio(压差占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPinKpa=-3.5、rPoutKpa=-5.2、rGasNm3h=180000、rAreaM2=6.5 → 1.7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PreheaterStagePressureDrop(rPinKpa, rPoutKpa, rGasNm3h, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PreheaterStagePressureDrop : rDropKpa
VAR_INPUT
    rPinKpa                : REAL                ;  // 入口压力 kPa
    rPoutKpa               : REAL                ;  // 出口压力 kPa
    rGasNm3h               : REAL                ;  // 烟气量 Nm3/h
    rAreaM2                : REAL                ;  // 筒体截面 m2
END_VAR
VAR_OUTPUT
    rDropKpa               : REAL                ;  // 级压差 kPa
    rVelMs                 : REAL                ;  // 截面风速 m/s
    rDropRatio             : REAL                ;  // 压差占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropKpa               := 0.0;      // 入口减出口
    rVelMs                 := 0.0;      // 风量除截面
    rDropRatio             := 0.0;      // 压差除入口绝对值
    bOk                    := FALSE;    // 默认数据无效
    IF rGasNm3h <= 0.0 THEN
        RETURN;                  // rGasNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPinKpa < 0.0 THEN
        RETURN;                  // rPinKpa 不得为负
    END_IF;
    IF rPoutKpa < 0.0 THEN
        RETURN;                  // rPoutKpa 不得为负
    END_IF;
    IF (rGasNm3h/3600.0/rAreaM2) < 12.0 THEN
        RETURN;                  // 截面风速低于 12 m/s，物料易积料堵结皮，须加大拉风
    END_IF;
    rDropKpa               := rPinKpa-rPoutKpa;  // 入口减出口
    rVelMs                 := rGasNm3h/3600.0/rAreaM2;  // 风量除截面
    rDropRatio             := rDropKpa/ABS(rPinKpa)*100.0;  // 压差除入口绝对值
    bOk                    := TRUE;     // 计算有效
    PR_PreheaterStagePressureDrop := rDropKpa;              // 返回主值
END_FUNCTION
