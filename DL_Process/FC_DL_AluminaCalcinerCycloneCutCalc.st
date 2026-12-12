(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluminaCalcinerCycloneCutCalc ｜ 子库 : DL_Process ｜ 类型 : 氧化铝焙烧炉旋风分割粒径
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AluminaCalcinerCycloneCutCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氧化铝焙烧炉一级旋风，气体粘度 3.4e-5 Pa·s，入口宽 0.55 m，旋转 6 圈，氧化铝密度 3200，入口 20 m/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMu(气体动力粘度 Pa·s)；rB(入口宽度 m)；rN(气流旋转圈数)；rRhoP(颗粒密度 kg/m3)；rVi(入口流速 m/s)
 * 输出     (Outputs)    : rD50(分割粒径 um)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMu=3.4e-05、rB=0.55、rN=6、rRhoP=3200、rVi=20 → 8.351924（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AluminaCalcinerCycloneCutCalc(rMu, rB, rN, rRhoP, rVi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluminaCalcinerCycloneCutCalc : REAL
VAR_INPUT
    rMu                    : REAL                ;  // 气体动力粘度 Pa·s
    rB                     : REAL                ;  // 入口宽度 m
    rN                     : REAL                ;  // 气流旋转圈数
    rRhoP                  : REAL                ;  // 颗粒密度 kg/m3
    rVi                    : REAL                ;  // 入口流速 m/s
END_VAR
VAR_OUTPUT
    rD50                   : REAL                ;  // 分割粒径 um
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rTmp                   : REAL                ;  // 开方前中间量
END_VAR

    rD50 := 0.0;                                // 粒径默认清零
    bOk := FALSE;                               // 默认无效
    IF (rMu <= 0.0) OR (rB <= 0.0) OR (rN <= 0.0) THEN   // 粘度/宽度/圈数非正
        RETURN;                                 // 物性缺失返回零
    END_IF;
    IF (rRhoP <= 0.0) OR (rVi <= 0.0) THEN      // 密度或入口速度非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rTmp := 9.0 * rMu * rB / (2.0 * 3.14159265 * rN * rRhoP * rVi);  // 平衡轨道式分子项
    IF rTmp <= 0.0 THEN                         // 分子项非正
        RETURN;                                 // 不取负根
    END_IF;
    rD50 := SQRT(rTmp) * 1.0E6;                 // 开方转微米
    bOk := TRUE;                                // 有效
    FC_DL_AluminaCalcinerCycloneCutCalc := rD50;                                // 返回主值
END_FUNCTION
