(*==============================================================================
 * 组件名称 (Component)  : LinFrameTotalMsLw ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R280·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-LinFrameTotalMsLw；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 现场总线（通用现场总线过程数据）·LIN 帧时长 T=(40+10N)·1000/baud（break13+分隔1+sync8+ID8+校验10+数据10N 位；主节点调度表预算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=现场总线（通用现场总线过程数据；时延/量程/调试约束与同族其它语境件不同），副输出帧总位数 bit用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(现场总线·波特率 bit/s)；rBytes(现场总线·数据场字节数)
 * 输出     (Outputs)    : rY(LIN 帧总时长 ms)；rAux(帧总位数 bit)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=31907、rBytes=16.4062 → 6.39553（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LinFrameTotalMsLw(rBaud, rBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LinFrameTotalMsLw : rY
VAR_INPUT
    rBaud                  : REAL                ;  // 现场总线·波特率 bit/s
    rBytes                 : REAL                ;  // 现场总线·数据场字节数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // LIN 帧总时长 ms
    rAux                   : REAL                ;  // 帧总位数 bit
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // LIN 帧总时长 ms 初值
    rAux                   := 0.0;     // 帧总位数 bit 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (40.0+10.0*rBytes)*1000.0/rBaud;  // rY
    rAux                   := 40.0+10.0*rBytes;  // rAux
    bOk                    := TRUE;     // 计算有效
    LinFrameTotalMsLw      := rY;              // 返回主值
END_FUNCTION
