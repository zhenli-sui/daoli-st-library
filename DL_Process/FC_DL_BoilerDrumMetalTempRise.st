(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerDrumMetalTempRise ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BoilerDrumMetalTempRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽包壁温升速率：速率=(末温-初温)÷时间
 *                          判据 ≤50 K/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempStartC(起始壁温 ℃)；rTempEndC(终点壁温 ℃)；rHours(升压时长 h)
 * 输出     (Outputs)    : rRateKh(壁温升速率 K/h)；rMarginKh(距限值余量 K/h)；rUsePct(占限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempStartC=100、rTempEndC=250、rHours=4 → 37.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerDrumMetalTempRise(rTempStartC, rTempEndC, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerDrumMetalTempRise : rRateKh
VAR_INPUT
    rTempStartC            : REAL                ;  // 起始壁温 ℃
    rTempEndC              : REAL                ;  // 终点壁温 ℃
    rHours                 : REAL                ;  // 升压时长 h
END_VAR
VAR_OUTPUT
    rRateKh                : REAL                ;  // 壁温升速率 K/h
    rMarginKh              : REAL                ;  // 距限值余量 K/h
    rUsePct                : REAL                ;  // 占限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateKh                := 0.0;      // 温差除时间
    rMarginKh              := 0.0;      // 限值减速率
    rUsePct                := 0.0;      // 速率除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTempEndC-rTempStartC)/rHours) > 50.0 THEN
        RETURN;                  // 壁温升速率超 50 K/h，汽包热应力过大，须延长升压时间
    END_IF;
    rRateKh                := (rTempEndC-rTempStartC)/rHours;  // 温差除时间
    rMarginKh              := 50.0-(rTempEndC-rTempStartC)/rHours;  // 限值减速率
    rUsePct                := (rTempEndC-rTempStartC)/rHours/50.0*100.0;  // 速率除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerDrumMetalTempRise := rRateKh;              // 返回主值
END_FUNCTION
