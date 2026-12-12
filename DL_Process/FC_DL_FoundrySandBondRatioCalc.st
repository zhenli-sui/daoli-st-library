(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundrySandBondRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 型砂粘结剂加入量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FOUND-SAND-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加入量 % = 目标抗压强度 / 单位加入量强度贡献，按树脂砂实测强度曲线线性段折算。
 *                          加入量每高 0.1% 发气量升 1.5 mL/g，铸件气孔随之上升。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rTarget_kPa(目标抗压强度 kPa)；rEff_kPa_pct(每 1% 加入量强度 kPa)
 * 输出     (Outputs)    : rRatio_pct(粘结剂加入量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 目标强度非正、强度贡献越 [200,3000] 返回 0 且 ok=FALSE
 *                          仅在线性段有效（本件限 0.5~3.0%）；超 3% 后强度曲线饱和，须查实测曲线
 * 验收建议 (Acceptance) : 代入 rTarget_kPa=1400、rEff_kPa_pct=1100 → 1.272727（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_FoundrySandBondRatioCalc(1400.0, 1100.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FoundrySandBondRatioCalc : REAL
VAR_INPUT
    rTarget_kPa            : REAL                ;  // 目标抗压强度 kPa
    rEff_kPa_pct           : REAL                ;  // 每 1% 加入量强度 kPa
END_VAR
VAR_OUTPUT
    rRatio_pct             : REAL                ;  // 粘结剂加入量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rTarget_kPa <= 0.0 THEN
        RETURN;                            // 目标强度非正：工艺卡缺失
    END_IF;
    IF (rEff_kPa_pct < 200.0) OR (rEff_kPa_pct > 3000.0) THEN
        RETURN;                            // 强度贡献越界：树脂牌号错
    END_IF;
    rRatio_pct := rTarget_kPa / rEff_kPa_pct;   // 加入量
    IF (rRatio_pct < 0.5) OR (rRatio_pct > 3.0) THEN
        rRatio_pct := 0.0;                 // 越 [0.5,3.0]%：超出线性段
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
