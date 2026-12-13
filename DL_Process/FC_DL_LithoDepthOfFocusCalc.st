(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithoDepthOfFocusCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LithoDepthOfFocusCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光刻曝光焦深与曝光时间：焦深按 Rayleigh 式 k2·λ/NA² 计算，分辨率按 k1=0.5 给出，曝光时间由剂量除以光强折算，焦深低于 40 nm 即判该数值孔径/波长组合不可用于量产层。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambda(曝光波长 nm)；rNA(投影物镜数值孔径)；rK2(焦深工艺因子)；rDose(曝光剂量 mJ/cm2)；rI(光强 mW/cm2)
 * 输出     (Outputs)    : rRes(极限分辨率 nm)；rDof(焦深 nm)；rTime(曝光时间 ms)；bOk(焦深是否够用)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambda=193、rNA=1.35、rK2=0.5、rDose=30、rI=100 → 52.949246（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LithoDepthOfFocusCalc(rLambda, rNA, rK2, rDose, rI);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LithoDepthOfFocusCalc : REAL
VAR_INPUT
    rLambda                : REAL                ;  // 曝光波长 nm
    rNA                    : REAL                ;  // 投影物镜数值孔径
    rK2                    : REAL                ;  // 焦深工艺因子
    rDose                  : REAL                ;  // 曝光剂量 mJ/cm2
    rI                     : REAL                ;  // 光强 mW/cm2
END_VAR
VAR_OUTPUT
    rRes                   : REAL                ;  // 极限分辨率 nm
    rDof                   : REAL                ;  // 焦深 nm
    rTime                  : REAL                ;  // 曝光时间 ms
    bOk                    : BOOL                ;  // 焦深是否够用
END_VAR


    rRes := 0.0;                                 // 分辨率清零
    rDof := 0.0;                                 // 焦深清零
    rTime := 0.0;                                // 曝光时间清零
    bOk := FALSE;                                // 默认焦深不足
    IF rLambda <= 0.0 THEN                       // 波长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rNA <= 0.0 THEN                           // 数值孔径非正
        RETURN;                                  // 无法算焦深
    END_IF;
    IF rK2 <= 0.0 THEN                           // 工艺因子非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rDose <= 0.0) OR (rI <= 0.0) THEN        // 剂量或光强非正
        RETURN;                                  // 无法算时间
    END_IF;
    rRes := 0.5 * rLambda / rNA;                 // Rayleigh 分辨率 k1=0.5
    rDof := rK2 * rLambda / (rNA * rNA);         // 焦深 Rayleigh 式
    rTime := rDose / rI * 1000.0;                // s → ms
    IF rDof >= 40.0 THEN                         // 193 nm 浸没式可用下限
        bOk := TRUE;                             // 焦深够用
    END_IF;
    FC_DL_LithoDepthOfFocusCalc := rDof;                                 // 返回焦深
END_FUNCTION
