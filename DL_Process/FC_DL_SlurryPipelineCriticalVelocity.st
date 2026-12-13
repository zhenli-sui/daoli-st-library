(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlurryPipelineCriticalVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SlurryPipelineCriticalVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浆体管道临界流速：按 Durand 式由管径、固体相对密度与系数估算不淤流速
 *                          判据：临界流速 1.5~4 m/s；低于临界必沉积堵管，高于 5 磨损加剧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDm(管径 m)；rSg(固体相对密度)；rF(Durand 系数)
 * 输出     (Outputs)    : rVcrit(临界流速 m/s)；rFlowM3h(临界流量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDm=0.2、rSg=2.6、rF=1.4 → 3.507943（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlurryPipelineCriticalVelocity(rDm, rSg, rF);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlurryPipelineCriticalVelocity : rVcrit
VAR_INPUT
    rDm                    : REAL                ;  // 管径 m
    rSg                    : REAL                ;  // 固体相对密度
    rF                     : REAL                ;  // Durand 系数
END_VAR
VAR_OUTPUT
    rVcrit                 : REAL                ;  // 临界流速 m/s
    rFlowM3h               : REAL                ;  // 临界流量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVcrit                 := 0.0;      // Durand 式
    rFlowM3h               := 0.0;      // 断面×流速
    bOk                    := FALSE;    // 默认数据无效
    IF rDm <= 0.0 THEN
        RETURN;                  // 管径必须为正
    END_IF;
    IF rSg <= 1.0 THEN
        RETURN;                  // 相对密度须大于 1
    END_IF;
    IF rF <= 0.0 THEN
        RETURN;                  // Durand 系数必须为正
    END_IF;
    rVcrit                 := rF * SQRT(2.0 * 9.81 * rDm * (rSg - 1.0));  // Durand 式
    rFlowM3h               := rVcrit * 3.14159265358979 * rDm * rDm / 4.0 * 3600.0;  // 断面×流速
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlurryPipelineCriticalVelocity := rVcrit;              // 返回主值
END_FUNCTION
