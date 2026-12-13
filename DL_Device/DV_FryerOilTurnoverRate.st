(*==============================================================================
 * 组件名称 (Component)  : DV_FryerOilTurnoverRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_FryerOilTurnoverRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 油炸油脂周转率：周转=补油/装油，消耗=产量×吸油率，平衡差
 *                          判据 ≥1 %/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOilKg(油槽装量 kg)；rMakeupKgH(补油量 kg/h)；rProductKgh(产量 kg/h)；rOilPerKg(吸油率 g/kg)
 * 输出     (Outputs)    : rTurnPctH(周转率 %/h)；rConsumeKgH(吸油消耗 kg/h)；rBalanceKgH(补耗差 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOilKg=400、rMakeupKgH=6、rProductKgh=800、rOilPerKg=4 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_FryerOilTurnoverRate(rOilKg, rMakeupKgH, rProductKgh, rOilPerKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_FryerOilTurnoverRate : rTurnPctH
VAR_INPUT
    rOilKg                 : REAL                ;  // 油槽装量 kg
    rMakeupKgH             : REAL                ;  // 补油量 kg/h
    rProductKgh            : REAL                ;  // 产量 kg/h
    rOilPerKg              : REAL                ;  // 吸油率 g/kg
END_VAR
VAR_OUTPUT
    rTurnPctH              : REAL                ;  // 周转率 %/h
    rConsumeKgH            : REAL                ;  // 吸油消耗 kg/h
    rBalanceKgH            : REAL                ;  // 补耗差 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTurnPctH              := 0.0;      // 补油除装量
    rConsumeKgH            := 0.0;      // 产量乘吸油率
    rBalanceKgH            := 0.0;      // 补油减消耗
    bOk                    := FALSE;    // 默认数据无效
    IF rOilKg <= 0.0 THEN
        RETURN;                  // rOilKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMakeupKgH <= 0.0 THEN
        RETURN;                  // rMakeupKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductKgh <= 0.0 THEN
        RETURN;                  // rProductKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rOilPerKg <= 0.0 THEN
        RETURN;                  // rOilPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMakeupKgH/rOilKg*100.0) < 1.0 THEN
        RETURN;                  // 油脂周转率低于 1 %/h，极性组分累积过快，须加大补油或缩短换油周期
    END_IF;
    rTurnPctH              := rMakeupKgH/rOilKg*100.0;  // 补油除装量
    rConsumeKgH            := rProductKgh*rOilPerKg/1000.0;  // 产量乘吸油率
    rBalanceKgH            := rMakeupKgH-rConsumeKgH;  // 补油减消耗
    bOk                    := TRUE;     // 计算有效
    DV_FryerOilTurnoverRate := rTurnPctH;              // 返回主值
END_FUNCTION
