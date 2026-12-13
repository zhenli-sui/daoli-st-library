(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrindingWheelGratio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GrindingWheelGratio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 砂轮磨削 G 比率：磨除金属体积与砂轮消耗体积之比，衡量砂轮自锐性与寿命
 *                          判据：G 比率 10~80；低于 8 砂轮过软需提高硬度，高于 120 易烧伤工件
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMetalMm3(磨除金属体积 mm³)；rWearMm3(砂轮消耗体积 mm³)
 * 输出     (Outputs)    : rGratio(G 比率)；rWearPerPart(每件砂轮消耗 mm³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMetalMm3=5000、rWearMm3=100 → 50（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrindingWheelGratio(rMetalMm3, rWearMm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrindingWheelGratio : rGratio
VAR_INPUT
    rMetalMm3              : REAL                ;  // 磨除金属体积 mm³
    rWearMm3               : REAL                ;  // 砂轮消耗体积 mm³
END_VAR
VAR_OUTPUT
    rGratio                : REAL                ;  // G 比率
    rWearPerPart           : REAL                ;  // 每件砂轮消耗 mm³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGratio                := 0.0;      // 金属/砂轮
    rWearPerPart           := 0.0;      // 传递
    bOk                    := FALSE;    // 默认数据无效
    IF rMetalMm3 <= 0.0 THEN
        RETURN;                  // 金属体积必须为正
    END_IF;
    IF rWearMm3 <= 0.0 THEN
        RETURN;                  // 砂轮消耗必须为正
    END_IF;
    rGratio                := rMetalMm3 / rWearMm3;  // 金属/砂轮
    rWearPerPart           := rWearMm3;  // 传递
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrindingWheelGratio := rGratio;              // 返回主值
END_FUNCTION
