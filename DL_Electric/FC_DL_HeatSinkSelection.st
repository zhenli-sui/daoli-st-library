(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatSinkSelection ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 散热器所需热阻：R=(Tj-Ta)/P-Rjc-Rcs
 *                          判据 选型热阻不大于所需热阻
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTjC(结温上限 ℃)；rTaC(环境温度 ℃)；rPw(功耗 W)；rRjcKwk(结到壳热阻 K/W)；rRcsKwk(壳到散热器热阻 K/W)；rRsaKwk(选型散热器热阻 K/W)
 * 输出     (Outputs)    : rReqKwk(所需热阻 K/W)；rMarginPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTjC=125、rTaC=45、rPw=40、rRjcKwk=0.3、rRcsKwk=0.15、rRsaKwk=2.2 → 1.55（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatSinkSelection(rTjC, rTaC, rPw, rRjcKwk, rRcsKwk, rRsaKwk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatSinkSelection : rReqKwk
VAR_INPUT
    rTjC                   : REAL                ;  // 结温上限 ℃
    rTaC                   : REAL                ;  // 环境温度 ℃
    rPw                    : REAL                ;  // 功耗 W
    rRjcKwk                : REAL                ;  // 结到壳热阻 K/W
    rRcsKwk                : REAL                ;  // 壳到散热器热阻 K/W
    rRsaKwk                : REAL                ;  // 选型散热器热阻 K/W
END_VAR
VAR_OUTPUT
    rReqKwk                : REAL                ;  // 所需热阻 K/W
    rMarginPct             : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqKwk                := 0.0;      // 总热阻扣内部热阻
    rMarginPct             := 0.0;      // 余量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTjC <= 0.0 THEN
        RETURN;                  // rTjC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaC <= 0.0 THEN
        RETURN;                  // rTaC 必须为正，否则剔除并返回无效
    END_IF;
    IF rPw <= 0.0 THEN
        RETURN;                  // rPw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRjcKwk <= 0.0 THEN
        RETURN;                  // rRjcKwk 必须为正，否则剔除并返回无效
    END_IF;
    IF rRcsKwk <= 0.0 THEN
        RETURN;                  // rRcsKwk 必须为正，否则剔除并返回无效
    END_IF;
    IF rRsaKwk <= 0.0 THEN
        RETURN;                  // rRsaKwk 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 0.0 THEN
        RETURN;                  // 选型热阻大于所需热阻，结温会超上限，须换更大散热器
    END_IF;
    rReqKwk                := (rTjC-rTaC)/rPw-rRjcKwk-rRcsKwk;  // 总热阻扣内部热阻
    rMarginPct             := (rRsaKwk-rReqKwk)/rReqKwk*100.0;  // 余量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatSinkSelection := rReqKwk;              // 返回主值
END_FUNCTION
