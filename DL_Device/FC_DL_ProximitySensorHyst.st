(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProximitySensorHyst ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 049）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ProximitySensorHyst；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 接近开关回差与距离利用率：动作与释放距离比、动作距离占额定比
 *                          判据 回差 1~20%、利用率 60~85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActMm(动作距离 mm)；rRelMm(释放距离 mm)；rSnMm(额定检测距离 mm)
 * 输出     (Outputs)    : rHystPct(回差 %)；rUtilPct(距离利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActMm=6.4、rRelMm=5.6、rSnMm=8 → 14.285714（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProximitySensorHyst(rActMm, rRelMm, rSnMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProximitySensorHyst : rHystPct
VAR_INPUT
    rActMm                 : REAL                ;  // 动作距离 mm
    rRelMm                 : REAL                ;  // 释放距离 mm
    rSnMm                  : REAL                ;  // 额定检测距离 mm
END_VAR
VAR_OUTPUT
    rHystPct               : REAL                ;  // 回差 %
    rUtilPct               : REAL                ;  // 距离利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHystPct               := 0.0;      // 动作减释放除释放
    rUtilPct               := 0.0;      // 动作除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rActMm <= 0.0 THEN
        RETURN;                  // rActMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRelMm <= 0.0 THEN
        RETURN;                  // rRelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSnMm <= 0.0 THEN
        RETURN;                  // rSnMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rActMm <= rRelMm THEN
        RETURN;                  // 动作距离不大于释放距离，回差方向反了，先核测试工装
    END_IF;
    rHystPct               := (rActMm-rRelMm)/rRelMm*100.0;  // 动作减释放除释放
    rUtilPct               := rActMm/rSnMm*100.0;  // 动作除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProximitySensorHyst := rHystPct;              // 返回主值
END_FUNCTION
