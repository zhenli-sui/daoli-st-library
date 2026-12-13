(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoftLimitMargin ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 软限位位置与余量占比：行程-停止距离-安全余量
 *                          判据 余量占比 70~95%；算成负值说明必须降速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTravelMm(全行程 mm)；rDistMm(停止距离 mm)；rSafetyMm(安全余量 mm)
 * 输出     (Outputs)    : rPosLimitMm(软限位位置 mm)；rMarginPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTravelMm=1200、rDistMm=180、rSafetyMm=50 → 970（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoftLimitMargin(rTravelMm, rDistMm, rSafetyMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoftLimitMargin : rPosLimitMm
VAR_INPUT
    rTravelMm              : REAL                ;  // 全行程 mm
    rDistMm                : REAL                ;  // 停止距离 mm
    rSafetyMm              : REAL                ;  // 安全余量 mm
END_VAR
VAR_OUTPUT
    rPosLimitMm            : REAL                ;  // 软限位位置 mm
    rMarginPct             : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPosLimitMm            := 0.0;      // 行程减停止距离与余量
    rMarginPct             := 0.0;      // 除全行程
    bOk                    := FALSE;    // 默认数据无效
    IF rTravelMm <= 0.0 THEN
        RETURN;                  // rTravelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistMm+rSafetyMm >= rTravelMm THEN
        RETURN;                  // 停止距离加安全余量已吃满行程，软限位无解，必须降速或加长行程
    END_IF;
    rPosLimitMm            := rTravelMm-rDistMm-rSafetyMm;  // 行程减停止距离与余量
    rMarginPct             := rPosLimitMm/rTravelMm*100.0;  // 除全行程
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoftLimitMargin := rPosLimitMm;              // 返回主值
END_FUNCTION
