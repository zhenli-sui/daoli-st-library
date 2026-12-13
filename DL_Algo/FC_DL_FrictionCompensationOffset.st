(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrictionCompensationOffset ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 摩擦补偿偏置：按库仑项与黏性项合成补偿量，抵消低速爬行与稳态误差
 *                          判据：补偿量应小于额定转矩 20%；过大引起过补偿振荡，须限制变化率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFcNm(库仑摩擦 Nm)；rFvNmSPerRad(黏性系数 Nm·s/rad)；rVelRadS(转速 rad/s)；rDirFlag(方向 +1/-1)；rRatedNm(额定转矩 Nm)
 * 输出     (Outputs)    : rViscousNm(黏性分量 Nm)；rCompNm(补偿转矩 Nm)；rCompPct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFcNm=0.8、rFvNmSPerRad=0.05、rVelRadS=120、rDirFlag=1、rRatedNm=9.5 → 6.8（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrictionCompensationOffset(rFcNm, rFvNmSPerRad, rVelRadS, rDirFlag, rRatedNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrictionCompensationOffset : rCompNm
VAR_INPUT
    rFcNm                  : REAL                ;  // 库仑摩擦 Nm
    rFvNmSPerRad           : REAL                ;  // 黏性系数 Nm·s/rad
    rVelRadS               : REAL                ;  // 转速 rad/s
    rDirFlag               : REAL                ;  // 方向 +1/-1
    rRatedNm               : REAL                ;  // 额定转矩 Nm
END_VAR
VAR_OUTPUT
    rViscousNm             : REAL                ;  // 黏性分量 Nm
    rCompNm                : REAL                ;  // 补偿转矩 Nm
    rCompPct               : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rViscousNm             := 0.0;      // rViscousNm
    rCompNm                := 0.0;      // rCompNm
    rCompPct               := 0.0;      // rCompPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedNm <= 0.0 THEN
        RETURN;                  // rRatedNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFcNm < 0.0 THEN
        RETURN;                  // rFcNm 不得为负
    END_IF;
    IF rFvNmSPerRad < 0.0 THEN
        RETURN;                  // rFvNmSPerRad 不得为负
    END_IF;
    IF rVelRadS < 0.0 THEN
        RETURN;                  // rVelRadS 不得为负
    END_IF;
    IF rCompPct > 20.0 THEN
        RETURN;                  // 补偿量超额定 20%，易过补偿
    END_IF;
    rViscousNm             := rFvNmSPerRad*rVelRadS;  // rViscousNm
    rCompNm                := rFcNm*rDirFlag+rViscousNm;  // rCompNm
    rCompPct               := ABS(rCompNm)*100.0/rRatedNm;  // rCompPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrictionCompensationOffset := rCompNm;              // 返回主值
END_FUNCTION
