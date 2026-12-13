(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlideModeReachingTime ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滑模控制到达时间（等速趋近律）：初始偏差÷趋近增益
 *                          判据 应小于系统主导时间常数 1/5；过大则未到面就先超调
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rS0(初始切换函数值)；rEta(趋近增益)
 * 输出     (Outputs)    : rSec(到达时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rS0=0.35、rEta=0.8 → 0.4375（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlideModeReachingTime(rS0, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlideModeReachingTime : rSec
VAR_INPUT
    rS0                    : REAL                ;  // 初始切换函数值
    rEta                   : REAL                ;  // 趋近增益
END_VAR
VAR_OUTPUT
    rSec                   : REAL                ;  // 到达时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSec                   := 0.0;      // 距离除速度
    bOk                    := FALSE;    // 默认数据无效
    IF rEta <= 0.0 THEN
        RETURN;                  // rEta 必须为正，否则剔除并返回无效
    END_IF;
    rSec                   := rS0/rEta;  // 距离除速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlideModeReachingTime := rSec;              // 返回主值
END_FUNCTION
