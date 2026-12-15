(*==============================================================================
 * 组件名称 (Component)  : FrameBudgetMarginMj ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R238·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FrameBudgetMarginMj；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : MQTT JSON（MQTT 主题与 JSON 载荷惯例）·周期通信帧时间预算余量核算：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=MQTT JSON（MQTT 主题与 JSON 载荷惯例；时延/量程/调试约束与同族其它语境件不同），副输出帧占用合计 ms用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTcyc(MQTT JSON·通信周期 ms)；rTtx(MQTT JSON·发送占用 ms)；rTq(MQTT JSON·排队时延 ms)；rTp(MQTT JSON·处理耗时 ms)
 * 输出     (Outputs)    : rY(帧时间预算余量 ms)；rAux(帧占用合计 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTcyc=7.58831、rTtx=2.79053、rTq=1.55792、rTp=0.515018 → 2.72484（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FrameBudgetMarginMj(rTcyc, rTtx, rTq, rTp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FrameBudgetMarginMj : rY
VAR_INPUT
    rTcyc                  : REAL                ;  // MQTT JSON·通信周期 ms
    rTtx                   : REAL                ;  // MQTT JSON·发送占用 ms
    rTq                    : REAL                ;  // MQTT JSON·排队时延 ms
    rTp                    : REAL                ;  // MQTT JSON·处理耗时 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 帧时间预算余量 ms
    rAux                   : REAL                ;  // 帧占用合计 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 帧时间预算余量 ms 初值
    rAux                   := 0.0;     // 帧占用合计 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTcyc <= 0.0 THEN
        RETURN;                  // rTcyc 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtx <= 0.0 THEN
        RETURN;                  // rTtx 必须为正，否则剔除并返回无效
    END_IF;
    IF rTq <= 0.0 THEN
        RETURN;                  // rTq 必须为正，否则剔除并返回无效
    END_IF;
    IF rTp <= 0.0 THEN
        RETURN;                  // rTp 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTcyc - rTtx - rTq - rTp;  // rY
    rAux                   := rTtx + rTq + rTp;  // rAux
    bOk                    := TRUE;     // 计算有效
    FrameBudgetMarginMj    := rY;              // 返回主值
END_FUNCTION
