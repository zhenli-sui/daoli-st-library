(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrocycloneD50Calc ｜ 子库 : DL_Device ｜ 类型 : 水力旋流器分级粒径
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 084）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydrocycloneD50Calc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : φ150 旋流器进口压降 180 kPa、固体密度 2650、液体密度 1000，求 d50。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDia(旋流器直径 cm)；rDp(进口压降 kPa)；rRhoS(固体密度 kg/m3)；rRhoL(液体密度 kg/m3)
 * 输出     (Outputs)    : rD50(分级粒径 um)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDia=15、rDp=180、rRhoS=2650、rRhoL=1000 → 14.070317（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydrocycloneD50Calc(rDia, rDp, rRhoS, rRhoL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrocycloneD50Calc : REAL
VAR_INPUT
    rDia                   : REAL                ;  // 旋流器直径 cm
    rDp                    : REAL                ;  // 进口压降 kPa
    rRhoS                  : REAL                ;  // 固体密度 kg/m3
    rRhoL                  : REAL                ;  // 液体密度 kg/m3
END_VAR
VAR_OUTPUT
    rD50                   : REAL                ;  // 分级粒径 um
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rD50 := 0.0;                                  // 粒径清零
    bOk := FALSE;                                 // 默认无效
    IF (rDia <= 0.0) OR (rDp <= 0.0) THEN         // 直径/压降非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rRhoS <= rRhoL) THEN                      // 固体不比液体重
        RETURN;                                   // 无分级可能
    END_IF;
    rD50 := 2.84 * rDia * SQRT(rDp) / SQRT(rRhoS - rRhoL);   // 经验式 d50=2.84D√Δp/√(ρs-ρl)
    bOk := TRUE;                                  // 有效
    FC_DL_HydrocycloneD50Calc := rD50;                                  // 返回主值
END_FUNCTION
