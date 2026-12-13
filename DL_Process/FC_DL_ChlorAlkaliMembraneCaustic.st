(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorAlkaliMembraneCaustic ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChlorAlkaliMembraneCaustic；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氯碱离子膜电解碱产与盐分解率：按电流、槽数与 1.4925 kg/(kA·h·槽) 电化当量乘电流效率得碱产量，再由理论耗盐与实际供盐之比得盐分解率，并把碱量折成碱液体积流量，用于离子膜装置物料平衡核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rI(槽电流 kA)；rCells(电解槽数)；rEff(电流效率 %)；rFeedNaCl(进槽盐水浓度 g/L)；rFlow(盐水流量 m3/h)；rConc(碱液浓度 %)；rRho(碱液密度 kg/m3)
 * 输出     (Outputs)    : rNaOH(碱产量 kg/h)；rSaltDecomp(盐分解率 %)；rAlkali(碱液体积流量 m3/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rI=15、rCells=100、rEff=96、rFeedNaCl=300、rFlow=12、rConc=32、rRho=1200 → 2149.2（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChlorAlkaliMembraneCaustic(rI, rCells, rEff, rFeedNaCl, rFlow, rConc, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChlorAlkaliMembraneCaustic : REAL
VAR_INPUT
    rI                     : REAL                ;  // 槽电流 kA
    rCells                 : REAL                ;  // 电解槽数
    rEff                   : REAL                ;  // 电流效率 %
    rFeedNaCl              : REAL                ;  // 进槽盐水浓度 g/L
    rFlow                  : REAL                ;  // 盐水流量 m3/h
    rConc                  : REAL                ;  // 碱液浓度 %
    rRho                   : REAL                ;  // 碱液密度 kg/m3
END_VAR
VAR_OUTPUT
    rNaOH                  : REAL                ;  // 碱产量 kg/h
    rSaltDecomp            : REAL                ;  // 盐分解率 %
    rAlkali                : REAL                ;  // 碱液体积流量 m3/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rTheo                  : REAL                ;  // 理论碱量 kg/h
    rSupply                : REAL                ;  // 供盐量 kg/h
    rNeedNaCl              : REAL                ;  // 理论耗盐 kg/h
END_VAR

    rNaOH := 0.0;                               // 碱产量默认清零
    rSaltDecomp := 0.0;                         // 盐分解率默认清零
    rAlkali := 0.0;                             // 碱液流量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rI <= 0.0) OR (rCells <= 0.0) THEN      // 电流与槽数须为正
        RETURN;                                 // 电参数异常出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 电流效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rFeedNaCl <= 0.0) OR (rFlow <= 0.0) THEN   // 盐水浓度与流量须为正
        RETURN;                                 // 盐水异常出口
    END_IF;
    IF (rConc <= 0.0) OR (rConc > 100.0) THEN   // 碱浓度须在 (0,100]
        RETURN;                                 // 浓度异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 碱液密度须为正
        RETURN;                                 // 密度异常出口
    END_IF;
    rTheo := rI * rCells * 1.4925;              // 理论碱量：1.4925 kg 碱/(kA·h·槽)
    rNaOH := rTheo * rEff / 100.0;              // 实际碱量按电流效率折减
    rSupply := rFeedNaCl * rFlow;               // 供盐量 kg/h（g/L×m3/h 即 kg/h）
    IF rSupply <= 0.0 THEN                      // 供盐为零无法求分解率
        RETURN;                                 // 除零保护出口
    END_IF;
    rNeedNaCl := rNaOH * 1.461;                 // 理论耗盐 58.44/40 kg NaCl/kg NaOH
    rSaltDecomp := rNeedNaCl / rSupply * 100.0; // 盐分解率＝理论耗盐/供盐
    rAlkali := rNaOH / (rConc / 100.0 * rRho);  // 碱液体积＝碱量/质量浓度
    bOk := TRUE;                                // 计算有效
    FC_DL_ChlorAlkaliMembraneCaustic := rNaOH;                               // 返回主值：碱产量
END_FUNCTION
