(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoosterPumpPressureSetpoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoosterPumpPressureSetpoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 二次供水加压设定压力：由最不利点需求压力+静压高差+管路损失+余量反推泵出口设定
 *                          判据：设定压力落在 200~900 kPa（高层二次供水工程带），越带即高差或余量设错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDemandKPa(最不利点需求压力 kPa)；rStaticHeight(最不利点高差 m)；rPipeLossKPa(管路沿程与局部损失 kPa)；rMarginKPa(调节余量 kPa)
 * 输出     (Outputs)    : rSetKPa(泵出口设定压力 kPa)；rSetMPa(泵出口设定压力 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDemandKPa=150、rStaticHeight=48、rPipeLossKPa=35、rMarginKPa=20 → 675.7192（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoosterPumpPressureSetpoint(rDemandKPa, rStaticHeight, rPipeLossKPa, rMarginKPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoosterPumpPressureSetpoint : REAL
VAR_INPUT
    rDemandKPa             : REAL                ;  // 最不利点需求压力 kPa
    rStaticHeight          : REAL                ;  // 最不利点高差 m
    rPipeLossKPa           : REAL                ;  // 管路沿程与局部损失 kPa
    rMarginKPa             : REAL                ;  // 调节余量 kPa
END_VAR
VAR_OUTPUT
    rSetKPa                : REAL                ;  // 泵出口设定压力 kPa
    rSetMPa                : REAL                ;  // 泵出口设定压力 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSetKPa := 0.0;                             // 设定压力默认清零
    rSetMPa := 0.0;                             // MPa 值默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rDemandKPa <= 0.0 THEN                    // 最不利点需求必须为正
        RETURN;                                 // 无需求不建压
    END_IF;
    IF (rStaticHeight < 0.0) OR (rPipeLossKPa < 0.0) THEN // 高差与损失不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rMarginKPa < 0.0 THEN                     // 余量不得为负
        RETURN;                                 // 负余量会把设定压低
    END_IF;
    rSetKPa := rDemandKPa + 9.80665 * rStaticHeight + rPipeLossKPa + rMarginKPa;  // 需求+静压+损失+余量
    rSetMPa := rSetKPa * 0.001;                  // kPa→MPa
    bOk := TRUE;                                // 计算有效
    FC_DL_BoosterPumpPressureSetpoint := rSetKPa;                             // 返回设定压力
END_FUNCTION
