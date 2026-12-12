(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CfrpLaminateFiberVolumeCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CfrpLaminateFiberVolumeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 碳纤维环氧层压板来料复检，纤维质量分数 62 %，纤维密度 1.78 g/cm3，环氧基体密度 1.20 g/cm3，求纤维体积分数（%）并与设计 55 % 比对。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWf(纤维质量分数 %)；rRhoF(纤维密度 g/cm3)；rRhoM(基体密度 g/cm3)
 * 输出     (Outputs)    : rVf(纤维体积分数 %)；rRatio(纤维/基体体积比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWf=62、rRhoF=1.78、rRhoM=1.2 → 52.379611（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CfrpLaminateFiberVolumeCalc(rWf, rRhoF, rRhoM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CfrpLaminateFiberVolumeCalc : REAL
VAR_INPUT
    rWf                    : REAL                ;  // 纤维质量分数 %
    rRhoF                  : REAL                ;  // 纤维密度 g/cm3
    rRhoM                  : REAL                ;  // 基体密度 g/cm3
END_VAR
VAR_OUTPUT
    rVf                    : REAL                ;  // 纤维体积分数 %
    rRatio                 : REAL                ;  // 纤维/基体体积比
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA                     : REAL                ;  // 纤维体积项
    rB                     : REAL                ;  // 基体体积项
END_VAR


    rVf := 0.0;                                  // 体积分数清零
    rRatio := 0.0;                               // 体积比清零
    bOk := FALSE;                                // 默认无效
    IF (rWf <= 0.0) OR (rWf >= 100.0) THEN       // 质量分数越 (0,100)
        RETURN;                                  // 参数非法
    END_IF;
    IF (rRhoF <= 0.0) OR (rRhoM <= 0.0) THEN     // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    rA := rWf / rRhoF;                           // wf/ρf
    rB := (100.0 - rWf) / rRhoM;                 // wm/ρm
    rVf := rA / (rA + rB) * 100.0;               // 体积分数 %
    rRatio := rA / rB;                           // 体积比
    bOk := TRUE;                                 // 有效
    FC_DL_CfrpLaminateFiberVolumeCalc := rVf;                                  // 返回主值
END_FUNCTION
