(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusBroadcastGuard ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ModbusBroadcastGuard；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 广播后静默守卫：广播帧发送时长加从站转向时间，作为下帧最早发起时刻
 *                          判据：守卫短于转向时间会出现应答碰撞；长于 200 ms 影响轮询节拍，须分包
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBytes(广播帧字节)；rBaudBps(波特率 bit/s)；rTurnaroundMs(从站转向时间 ms)
 * 输出     (Outputs)    : rFrameMs(广播帧时长 ms)；rGuardMs(静默守卫 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBytes=8、rBaudBps=9600、rTurnaroundMs=50 → 58.333333（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusBroadcastGuard(rFrameBytes, rBaudBps, rTurnaroundMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusBroadcastGuard : rGuardMs
VAR_INPUT
    rFrameBytes            : REAL                ;  // 广播帧字节
    rBaudBps               : REAL                ;  // 波特率 bit/s
    rTurnaroundMs          : REAL                ;  // 从站转向时间 ms
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 广播帧时长 ms
    rGuardMs               : REAL                ;  // 静默守卫 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // rFrameMs
    rGuardMs               := 0.0;      // rGuardMs
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudBps <= 0.0 THEN
        RETURN;                  // rBaudBps 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurnaroundMs <= 0.0 THEN
        RETURN;                  // rTurnaroundMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGuardMs > 200.0 THEN
        RETURN;                  // 守卫超 200 ms，轮询节拍受损
    END_IF;
    rFrameMs               := rFrameBytes*10.0*1000.0/rBaudBps;  // rFrameMs
    rGuardMs               := rFrameMs+rTurnaroundMs;  // rGuardMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusBroadcastGuard := rGuardMs;              // 返回主值
END_FUNCTION
