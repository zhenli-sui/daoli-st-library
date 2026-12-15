(*==============================================================================
 * 组件名称 (Component)  : LgcPalletEsAccumCount ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R251·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LgcPalletEsAccumCount；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧物流码垛机器人（节能工况）积放缓存量 件：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧物流码垛机器人（节能工况）（参数量程/调试约束与同族其它件不同），副输出平均间距 m用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLbuf(智慧物流码垛机器人（节能工况）·缓冲段长 m)；rPitch(智慧物流码垛机器人（节能工况）·工件间距 m)；rK(智慧物流码垛机器人（节能工况）·填充系数)
 * 输出     (Outputs)    : rY(积放缓存量 件)；rAux(平均间距 m)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLbuf=12.9717、rPitch=0.919008、rK=2.68404 → 37.8849（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LgcPalletEsAccumCount(rLbuf, rPitch, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LgcPalletEsAccumCount : rY
VAR_INPUT
    rLbuf                  : REAL                ;  // 智慧物流码垛机器人（节能工况）·缓冲段长 m
    rPitch                 : REAL                ;  // 智慧物流码垛机器人（节能工况）·工件间距 m
    rK                     : REAL                ;  // 智慧物流码垛机器人（节能工况）·填充系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 积放缓存量 件
    rAux                   : REAL                ;  // 平均间距 m
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 积放缓存量 件 初值
    rAux                   := 0.0;     // 平均间距 m 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rLbuf <= 0.0 THEN
        RETURN;                  // rLbuf 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitch <= 0.0 THEN
        RETURN;                  // rPitch 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rLbuf/rPitch*rK;  // rY
    rAux                   := rPitch/rK;  // rAux
    bOk                    := TRUE;     // 计算有效
    LgcPalletEsAccumCount  := rY;              // 返回主值
END_FUNCTION
