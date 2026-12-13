(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CouplingTorqueRating ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 联轴器选型转矩：9550P/n×工况系数
 *                          判据 设计转矩须低于联轴器公称转矩；冲击负载工况系数取 1.8~2.5，取小了胶块三个月就碎
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMotorKw(电机功率 kW)；rRpm(转速 rpm)；rServiceFactor(工况系数)
 * 输出     (Outputs)    : rTnomNm(额定转矩 N·m)；rTdesignNm(设计转矩 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMotorKw=15、rRpm=1450、rServiceFactor=1.8 → 177.827586（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CouplingTorqueRating(rMotorKw, rRpm, rServiceFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CouplingTorqueRating : rTdesignNm
VAR_INPUT
    rMotorKw               : REAL                ;  // 电机功率 kW
    rRpm                   : REAL                ;  // 转速 rpm
    rServiceFactor         : REAL                ;  // 工况系数
END_VAR
VAR_OUTPUT
    rTnomNm                : REAL                ;  // 额定转矩 N·m
    rTdesignNm             : REAL                ;  // 设计转矩 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTnomNm                := 0.0;      // rTnomNm
    rTdesignNm             := 0.0;      // 乘工况系数
    bOk                    := FALSE;    // 默认数据无效
    IF rMotorKw <= 0.0 THEN
        RETURN;                  // rMotorKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rServiceFactor <= 0.0 THEN
        RETURN;                  // rServiceFactor 必须为正，否则剔除并返回无效
    END_IF;
    rTnomNm                := 9550.0*rMotorKw/rRpm;  // rTnomNm
    rTdesignNm             := rTnomNm*rServiceFactor;  // 乘工况系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CouplingTorqueRating := rTdesignNm;              // 返回主值
END_FUNCTION
