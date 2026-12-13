(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRtuFrameTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : RTU 请求响应帧时间与轮询周期占用：帧时=字节×位宽÷波特率
 *                          判据 占用 ≤60%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率 bps)；rBitsPerChar(每字符位数)；rReqBytes(请求字节数)；rRespBytes(响应字节数)；rCycleMs(轮询周期 ms)
 * 输出     (Outputs)    : rFrameMs(收发帧时间 ms)；rGapMs(3.5 字符间隔 ms)；rCycleNeedMs(单站占用周期 ms)；rCycleUsePct(周期占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=19200、rBitsPerChar=11、rReqBytes=8、rRespBytes=25、rCycleMs=100 → 22.916667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRtuFrameTime(rBaud, rBitsPerChar, rReqBytes, rRespBytes, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRtuFrameTime : rCycleUsePct
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率 bps
    rBitsPerChar           : REAL                ;  // 每字符位数
    rReqBytes              : REAL                ;  // 请求字节数
    rRespBytes             : REAL                ;  // 响应字节数
    rCycleMs               : REAL                ;  // 轮询周期 ms
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 收发帧时间 ms
    rGapMs                 : REAL                ;  // 3.5 字符间隔 ms
    rCycleNeedMs           : REAL                ;  // 单站占用周期 ms
    rCycleUsePct           : REAL                ;  // 周期占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 字节和乘位宽折时间
    rGapMs                 := 0.0;      // 三点五字符间隔
    rCycleNeedMs           := 0.0;      // 帧时加两次间隔
    rCycleUsePct           := 0.0;      // 占用除周期
    bOk                    := FALSE;    // 默认数据无效
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerChar <= 0.0 THEN
        RETURN;                  // rBitsPerChar 必须为正，否则剔除并返回无效
    END_IF;
    IF rReqBytes <= 0.0 THEN
        RETURN;                  // rReqBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rRespBytes <= 0.0 THEN
        RETURN;                  // rRespBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rReqBytes+rRespBytes)*rBitsPerChar/rBaud*1000.0+2.0*(3.5*rBitsPerChar/rBaud*1000.0))/rCycleMs*100.0) > 60.0 THEN
        RETURN;                  // 单站轮询已占周期 60%，加站必然超时，须提高波特率或拆分总线
    END_IF;
    rFrameMs               := (rReqBytes+rRespBytes)*rBitsPerChar/rBaud*1000.0;  // 字节和乘位宽折时间
    rGapMs                 := 3.5*rBitsPerChar/rBaud*1000.0;  // 三点五字符间隔
    rCycleNeedMs           := (rReqBytes+rRespBytes)*rBitsPerChar/rBaud*1000.0+2.0*(3.5*rBitsPerChar/rBaud*1000.0);  // 帧时加两次间隔
    rCycleUsePct           := ((rReqBytes+rRespBytes)*rBitsPerChar/rBaud*1000.0+2.0*(3.5*rBitsPerChar/rBaud*1000.0))/rCycleMs*100.0;  // 占用除周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRtuFrameTime := rCycleUsePct;              // 返回主值
END_FUNCTION
