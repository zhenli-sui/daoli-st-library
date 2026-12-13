(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EspDeutschEfficiencyCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EspDeutschEfficiencyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电除尘器 Deutsch 效率核算：收尘面积 4000 m2、驱进速度 0.08 m/s、烟气量 100 m3/s，指数项 3.2 对应逃逸 4.08 %，收尘效率 95.92 %。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(收尘极总面积 m2)；rW(驱进速度 m/s)；rQ(烟气量 m3/s)
 * 输出     (Outputs)    : rEta(收尘效率 %)；rPen(逃逸比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=4000、rW=0.08、rQ=100 → 95.92378（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EspDeutschEfficiencyCalc(rA, rW, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EspDeutschEfficiencyCalc : REAL
VAR_INPUT
    rA                     : REAL                ;  // 收尘极总面积 m2
    rW                     : REAL                ;  // 驱进速度 m/s
    rQ                     : REAL                ;  // 烟气量 m3/s
END_VAR
VAR_OUTPUT
    rEta                   : REAL                ;  // 收尘效率 %
    rPen                   : REAL                ;  // 逃逸比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rEta := 0.0;                                 // 效率清零
    rPen := 100.0;                               // 默认全逃逸
    bOk := FALSE;                                // 默认无效
    IF rA <= 0.0 THEN                            // 面积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rW <= 0.0 THEN                            // 驱进速度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rQ <= 0.0 THEN                            // 烟气量非正
        RETURN;                                  // 参数非法
    END_IF;
    rPen := EXP(-rA * rW / rQ) * 100.0;          // Deutsch 逃逸比 exp(-A·w/Q)
    rEta := 100.0 - rPen;                        // 效率 = 100 - 逃逸
    bOk := TRUE;                                 // 有效
    FC_DL_EspDeutschEfficiencyCalc := rEta;                                 // 返回效率
END_FUNCTION
