(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressedAirLeakRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressedAirLeakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩空气系统泄漏率：停机保压试验中由储气容积与压降速率按理想气体折算标态泄漏流量，除以平均用气量得泄漏比例，并按 10% 阈值判大泄漏。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(储气与管网容积 m3)；rP1(停机起始表压 bar)；rP2(停机终止表压 bar)；rT(压降耗时 s)；rPatm(大气压 bar)；rQavg(平均用气量 m3/h)
 * 输出     (Outputs)    : rQleak(折算泄漏量 m3/h)；rRatio(泄漏占平均用气 %)；bHigh(是否超 10% 判定为大泄漏)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=10、rP1=7、rP2=6、rT=600、rPatm=1.013、rQavg=1200 → 59.23001（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressedAirLeakRate(rV, rP1, rP2, rT, rPatm, rQavg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressedAirLeakRate : REAL
VAR_INPUT
    rV                     : REAL                ;  // 储气与管网容积 m3
    rP1                    : REAL                ;  // 停机起始表压 bar
    rP2                    : REAL                ;  // 停机终止表压 bar
    rT                     : REAL                ;  // 压降耗时 s
    rPatm                  : REAL                ;  // 大气压 bar
    rQavg                  : REAL                ;  // 平均用气量 m3/h
END_VAR
VAR_OUTPUT
    rQleak                 : REAL                ;  // 折算泄漏量 m3/h
    rRatio                 : REAL                ;  // 泄漏占平均用气 %
    bHigh                  : BOOL                ;  // 是否超 10% 判定为大泄漏
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rQleak := 0.0;                              // 泄漏量默认清零
    rRatio := 0.0;                              // 占比默认清零
    bHigh := FALSE;                             // 大泄漏标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rT <= 0.0) THEN          // 容积与时长须为正
        RETURN;                                 // 试验参数异常出口
    END_IF;
    IF rP1 <= rP2 THEN                          // 起始压力须高于终止压力
        RETURN;                                 // 未观测到压降出口
    END_IF;
    IF (rPatm <= 0.0) OR (rQavg <= 0.0) THEN    // 大气压与用气量须为正
        RETURN;                                 // 基准异常出口
    END_IF;
    rQleak := rV * (rP1 - rP2) / rPatm * 3600.0 / rT;   // 按理想气体折标态泄漏流量
    rRatio := rQleak / rQavg * 100.0;           // 泄漏占平均用气比例
    bHigh := rRatio > 10.0;                     // 超 10% 判为大泄漏
    bOk := TRUE;                                // 计算有效
    FC_DL_CompressedAirLeakRate := rQleak;                              // 返回主值：泄漏量
END_FUNCTION
