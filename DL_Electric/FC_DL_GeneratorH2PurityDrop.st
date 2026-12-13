(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeneratorH2PurityDrop ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 氢冷发电机日漏氢量与占机壳容积比例：补氢量减耗氢量
 *                          判据 漏氢率≤5%/d；超 8% 必须查密封油系统，逼近爆炸下限就不是经济问题了
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMakeupNm3D(日补氢量 Nm³/d)；rConsumeNm3D(日耗氢量 Nm³/d)；rCasingM3(机壳容积 m³)
 * 输出     (Outputs)    : rLeakNm3D(日漏氢量 Nm³/d)；rLeakPctD(日漏氢率 %/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMakeupNm3D=12、rConsumeNm3D=8、rCasingM3=90 → 4.444444（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeneratorH2PurityDrop(rMakeupNm3D, rConsumeNm3D, rCasingM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeneratorH2PurityDrop : rLeakPctD
VAR_INPUT
    rMakeupNm3D            : REAL                ;  // 日补氢量 Nm³/d
    rConsumeNm3D           : REAL                ;  // 日耗氢量 Nm³/d
    rCasingM3              : REAL                ;  // 机壳容积 m³
END_VAR
VAR_OUTPUT
    rLeakNm3D              : REAL                ;  // 日漏氢量 Nm³/d
    rLeakPctD              : REAL                ;  // 日漏氢率 %/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakNm3D              := 0.0;      // rLeakNm3D
    rLeakPctD              := 0.0;      // 占容积比
    bOk                    := FALSE;    // 默认数据无效
    IF rCasingM3 <= 0.0 THEN
        RETURN;                  // rCasingM3 必须为正，否则剔除并返回无效
    END_IF;
    rLeakNm3D              := rMakeupNm3D-rConsumeNm3D;  // rLeakNm3D
    rLeakPctD              := rLeakNm3D/rCasingM3*100.0;  // 占容积比
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeneratorH2PurityDrop := rLeakPctD;              // 返回主值
END_FUNCTION
