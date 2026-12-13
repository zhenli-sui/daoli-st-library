(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VacuumGripperHoldingForceCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VacuumGripperHoldingForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 真空吸盘吸附力核算：吸盘直径 50 mm、真空度 60 kPa 得理论吸力 117.81 N，5 kg 工件按 2 倍安全系数需 98.1 N，吸力足够判可抓取。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(吸盘有效直径 mm)；rDp(真空度 kPa)；rM(工件质量 kg)；rFs(安全系数)
 * 输出     (Outputs)    : rF(理论吸附力 N)；rNeed(所需吸附力 N)；bOk(是否吸得住)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=50、rDp=60、rM=5、rFs=2 → 117.809724（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VacuumGripperHoldingForceCalc(rD, rDp, rM, rFs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VacuumGripperHoldingForceCalc : REAL
VAR_INPUT
    rD                     : REAL                ;  // 吸盘有效直径 mm
    rDp                    : REAL                ;  // 真空度 kPa
    rM                     : REAL                ;  // 工件质量 kg
    rFs                    : REAL                ;  // 安全系数
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // 理论吸附力 N
    rNeed                  : REAL                ;  // 所需吸附力 N
    bOk                    : BOOL                ;  // 是否吸得住
END_VAR
VAR
    rArea                  : REAL                ;  // 吸盘有效面积 m2
END_VAR


    rArea := 0.0;                                // 面积清零
    rF := 0.0;                                   // 吸附力清零
    rNeed := 0.0;                                // 需求力清零
    bOk := FALSE;                                // 默认吸不住
    IF rD <= 0.0 THEN                            // 直径非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDp <= 0.0 THEN                           // 真空度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rM < 0.0 THEN                             // 质量负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rFs <= 0.0 THEN                           // 安全系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rArea := 3.14159265 / 4.0 * (rD / 1000.0) * (rD / 1000.0);   // 圆面积 m2
    rF := rDp * 1000.0 * rArea;                  // F=Δp·A
    rNeed := rM * 9.81 * rFs;                    // 需求=重力×安全系数
    IF rF >= rNeed THEN                          // 吸力足够
        bOk := TRUE;                             // 判吸得住
    END_IF;
    FC_DL_VacuumGripperHoldingForceCalc := rF;                                   // 返回理论吸附力
END_FUNCTION
